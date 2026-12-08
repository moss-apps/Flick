//! DST frame decoding (ISO/IEC 14496-3, 10.6 and 10.7).

use anyhow::{bail, Result};

use super::arith::ArithDecoder;
use super::bitreader::BitReader;
use super::header::{parse_header, MAX_CHANNELS};
use super::source_model::SourceModel;

pub struct DstFrameDecoder {
    source: SourceModel,
}

impl DstFrameDecoder {
    pub fn new() -> Self {
        Self {
            source: SourceModel::new(),
        }
    }

    /// Decode one DSTF payload into interleaved, MSB-first DSD bytes.
    ///
    /// `out` must be exactly `frame_length * channels` bytes.
    pub fn decode(
        &mut self,
        payload: &[u8],
        channels: usize,
        frame_length: u32,
        out: &mut [u8],
    ) -> Result<()> {
        if channels == 0 || channels > MAX_CHANNELS {
            bail!("DST channel count {channels} is outside the supported range");
        }
        let expected_len = (frame_length as usize)
            .checked_mul(channels)
            .ok_or_else(|| anyhow::anyhow!("DST frame output size overflows"))?;
        if out.len() != expected_len {
            bail!(
                "DST output buffer has {} bytes, expected {}",
                out.len(),
                expected_len
            );
        }

        let mut reader = BitReader::new(payload);
        let header = parse_header(&mut reader, channels, frame_length)?;

        if !header.coded {
            reader.align_to_byte();
            let raw = reader.byte_slice(expected_len)?;
            out.copy_from_slice(raw);
            return Ok(());
        }

        let mut arithmetic = ArithDecoder::init(&mut reader)?;
        self.source.reset(&header);

        // DST_X_Bit is arithmetic-coded with a probability derived from the
        // first filter coefficient and then discarded.
        let coefficient = (header.filters.coef[0][0] as u32) & 0x7F;
        let probability = reverse_7_bits(coefficient) + 1;
        let _ = arithmetic.decode_bit_from(probability, &mut reader);

        let bits_per_channel = (frame_length as usize)
            .checked_mul(8)
            .ok_or_else(|| anyhow::anyhow!("DST bit count overflows"))?;
        let mut accumulators = [0u8; MAX_CHANNELS];

        for bit_index in 0..bits_per_channel {
            for channel in 0..channels {
                let (probability, sign) = self.source.predict(&header, channel, bit_index);
                let decoded = arithmetic.decode_bit_from(probability, &mut reader);
                let bit = self.source.commit(channel, decoded, sign);
                accumulators[channel] = (accumulators[channel] << 1) | bit;
            }

            if bit_index & 7 == 7 {
                let byte_index = bit_index >> 3;
                for channel in 0..channels {
                    out[byte_index * channels + channel] = accumulators[channel];
                    accumulators[channel] = 0;
                }
            }
        }

        Ok(())
    }
}

fn reverse_7_bits(value: u32) -> u32 {
    let mut reversed = 0u32;
    for bit in 0..7 {
        reversed = (reversed << 1) | ((value >> bit) & 1);
    }
    reversed
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::audio::dsd_engine::format::dst::header::parse_header;

    struct BitWriter {
        bytes: Vec<u8>,
        bit_len: usize,
    }

    impl BitWriter {
        fn new() -> Self {
            Self {
                bytes: Vec::new(),
                bit_len: 0,
            }
        }

        fn write_bit(&mut self, bit: u8) {
            let byte = self.bit_len / 8;
            if byte == self.bytes.len() {
                self.bytes.push(0);
            }
            if bit & 1 != 0 {
                self.bytes[byte] |= 1 << (7 - (self.bit_len & 7));
            }
            self.bit_len += 1;
        }

        fn write_bits(&mut self, value: u32, count: usize) {
            for bit in (0..count).rev() {
                self.write_bit(((value >> bit) & 1) as u8);
            }
        }

        fn write_signed(&mut self, value: i32, count: usize) {
            self.write_bits(value as u32 & ((1 << count) - 1), count);
        }

        fn finish_byte(&mut self) {
            while self.bit_len & 7 != 0 {
                self.write_bit(0);
            }
        }
    }

    #[derive(Clone, Copy)]
    struct ArithNode {
        prev_c: u16,
        bits: u16,
        count: u8,
    }

    struct ArithStep {
        a_minus_q: u32,
        count: u8,
    }

    /// Find one valid arithmetic bitstream for the requested (E, P) events.
    ///
    /// This is a test-only search over the decoder's 12-bit C register. It
    /// avoids sharing an encoder implementation with the decoder, so a
    /// regression in either direction cannot hide behind a matching inverse.
    fn encode_events(events: &[(u8, u32)]) -> Vec<u8> {
        let mut a = 0xFFFu32;
        let mut steps = Vec::with_capacity(events.len());
        for &(encoded, probability) in events {
            let k = (a >> 8) | ((a >> 7) & 1);
            let q = k * probability;
            let a_minus_q = a - q;
            let mut next_a = if encoded == 1 { q } else { a_minus_q };
            let mut count = 0u8;
            while next_a < 0x800 {
                next_a <<= 1;
                count += 1;
            }
            assert!(next_a > 0);
            steps.push(ArithStep { a_minus_q, count });
            a = next_a;
        }

        let mut active = vec![true; 4096];
        let mut nodes: Vec<Vec<Option<ArithNode>>> = Vec::with_capacity(events.len());
        for (index, &(encoded, _)) in events.iter().enumerate() {
            let step = &steps[index];
            let mut next = vec![None; 4096];
            for c in 0..4096usize {
                if !active[c] {
                    continue;
                }
                let bit = if c as u32 >= step.a_minus_q { 1 } else { 0 };
                if bit != encoded {
                    continue;
                }
                let c_interval = if encoded == 1 {
                    c as u32 - step.a_minus_q
                } else {
                    c as u32
                };
                let patterns = 1usize << step.count;
                for pattern in 0..patterns {
                    let mut next_c = c_interval;
                    for index in 0..step.count as usize {
                        let bit = (pattern >> (step.count as usize - 1 - index)) & 1;
                        next_c = ((next_c << 1) | bit as u32) & 0xFFF;
                    }
                    let next_c = next_c as usize;
                    if next[next_c].is_none() {
                        next[next_c] = Some(ArithNode {
                            prev_c: c as u16,
                            bits: pattern as u16,
                            count: step.count,
                        });
                    }
                }
            }
            assert!(
                next.iter().any(Option::is_some),
                "no arithmetic state for event {index}"
            );
            active = next.iter().map(Option::is_some).collect();
            nodes.push(next);
        }

        let mut c = (0..4096usize)
            .find(|&index| active[index])
            .expect("arithmetic search produced a state");
        let mut chunks = Vec::with_capacity(events.len());
        for index in (0..events.len()).rev() {
            let node = nodes[index][c].expect("arithmetic predecessor");
            chunks.push((node.bits, node.count));
            c = node.prev_c as usize;
        }
        chunks.reverse();

        let mut bits = Vec::new();
        bits.push(0);
        for index in (0..12).rev() {
            bits.push(((c >> index) & 1) as u8);
        }
        for (pattern, count) in chunks {
            for index in 0..count as usize {
                bits.push(((pattern >> (count as usize - 1 - index)) & 1) as u8);
            }
        }
        bits
    }

    fn write_header(
        writer: &mut BitWriter,
        channels: usize,
        coefficients: &[i16],
        probabilities: &[u8],
        half_prob: bool,
    ) {
        writer.write_bit(1); // Processing_Mode = DST coded
        writer.write_bit(1); // Same_Segmentation
        writer.write_bit(1); // Same_Segm_For_All_Channels
        writer.write_bit(1); // End_Of_Channel_Segm: one segment
        writer.write_bit(1); // Same_Mapping
        writer.write_bit(1); // Same_Maps_For_All_Channels
        for _ in 0..channels {
            writer.write_bit(half_prob as u8);
        }

        writer.write_bits(coefficients.len() as u32 - 1, 7);
        writer.write_bit(0); // Coded_Filter_Coef_Set = 0
        for coefficient in coefficients {
            writer.write_signed(*coefficient as i32, 9);
        }

        writer.write_bits(probabilities.len() as u32 - 1, 6);
        writer.write_bit(0); // Coded_Ptable = 0
        for probability in probabilities {
            writer.write_bits(*probability as u32 - 1, 7);
        }
    }

    fn coded_frame(
        channels: usize,
        frame_length: u32,
        coefficients: &[i16],
        probabilities: &[u8],
        half_prob: bool,
    ) -> (Vec<u8>, Vec<u8>, u32) {
        let mut writer = BitWriter::new();
        write_header(
            &mut writer,
            channels,
            coefficients,
            probabilities,
            half_prob,
        );

        let header_bytes = writer.bytes.clone();
        let header_bit_len = writer.bit_len;
        let mut header_reader = BitReader::new(&header_bytes);
        let header =
            parse_header(&mut header_reader, channels, frame_length).expect("test header parses");
        assert_eq!(header_reader.bit_position(), header_bit_len);

        let mut events = Vec::new();
        let coefficient = (header.filters.coef[0][0] as u32) & 0x7F;
        events.push((0, reverse_7_bits(coefficient) + 1));

        let mut model = SourceModel::new();
        model.reset(&header);
        let expected_len = frame_length as usize * channels;
        let mut expected = vec![0u8; expected_len];

        for bit_index in 0..frame_length as usize * 8 {
            for channel in 0..channels {
                let (probability, sign) = model.predict(&header, channel, bit_index);
                let wanted = ((bit_index as u32)
                    .wrapping_mul(2_654_435_761)
                    .wrapping_add(channel as u32 * 97)
                    >> 13)
                    & 1;
                let encoded = (wanted as u8) ^ sign;
                events.push((encoded, probability));
                let decoded = model.commit(channel, encoded, sign);
                assert_eq!(decoded, wanted as u8);
                if decoded != 0 {
                    expected[(bit_index >> 3) * channels + channel] |= 1 << (7 - (bit_index & 7));
                }
            }
        }

        for bit in encode_events(&events) {
            writer.write_bit(bit);
        }
        writer.finish_byte();
        (writer.bytes, expected, header_bit_len as u32)
    }

    fn round_trip(channels: usize, coefficients: &[i16], probabilities: &[u8], half_prob: bool) {
        let frame_length = 1;
        let (payload, expected, _) = coded_frame(
            channels,
            frame_length,
            coefficients,
            probabilities,
            half_prob,
        );
        let mut decoder = DstFrameDecoder::new();
        let mut decoded = vec![0u8; frame_length as usize * channels];
        decoder
            .decode(&payload, channels, frame_length, &mut decoded)
            .expect("decode coded frame");
        assert_eq!(decoded, expected);
    }

    #[test]
    fn decodes_minimal_coded_stereo_frame() {
        round_trip(2, &[16, -8, 4, -2, 1, 0, 0, 0], &[32, 64, 96, 128], true);
    }

    #[test]
    fn decodes_coded_frame_without_half_probability() {
        round_trip(2, &[8, -4, 2, -1], &[16, 48, 80], false);
    }

    #[test]
    fn decodes_coded_six_channel_frame() {
        round_trip(6, &[16, -8, 4, -2, 1, 0, 0, 0], &[32, 64, 96, 128], true);
    }

    #[test]
    fn decodes_coded_mono_frame_with_single_tap() {
        round_trip(1, &[-32], &[1, 128], false);
    }
}
