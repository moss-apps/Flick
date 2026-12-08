//! DST source model and predictor (ISO/IEC 14496-3, 10.7.2.3).

use super::header::{FrameHeader, MAX_CHANNELS, MAX_ELEMENTS, MAX_PRED_ORDER, MAX_SEGMENTS};

const TABLE_GROUPS: usize = MAX_PRED_ORDER / 8;
const TABLE_ENTRIES: usize = 256;
const TABLES_SIZE: usize = MAX_ELEMENTS * TABLE_GROUPS * TABLE_ENTRIES;
const HISTORY_INIT: u64 = 0xAAAA_AAAA_AAAA_AAAA;

pub struct SourceModel {
    hist_lo: [u64; MAX_CHANNELS],
    hist_hi: [u64; MAX_CHANNELS],
    tables: Vec<i16>,
}

impl SourceModel {
    pub fn new() -> Self {
        Self {
            hist_lo: [HISTORY_INIT; MAX_CHANNELS],
            hist_hi: [HISTORY_INIT; MAX_CHANNELS],
            tables: vec![0; TABLES_SIZE],
        }
    }

    pub fn reset(&mut self, header: &FrameHeader) {
        self.hist_lo = [HISTORY_INIT; MAX_CHANNELS];
        self.hist_hi = [HISTORY_INIT; MAX_CHANNELS];

        for filter in 0..header.filters.nr {
            let pred_order = header.filters.pred_order[filter] as usize;
            let groups = (pred_order + 7) / 8;
            for group in 0..groups {
                let mut table = [0i16; TABLE_ENTRIES];
                let mut base = 0i32;
                for tap_in_group in 0..8 {
                    let tap = group * 8 + tap_in_group;
                    if tap < pred_order {
                        base -= header.filters.coef[filter][tap] as i32;
                    }
                }
                table[0] = base as i16;

                for bit in 0..8 {
                    let tap = group * 8 + bit;
                    let coefficient = if tap < pred_order {
                        header.filters.coef[filter][tap] as i32
                    } else {
                        0
                    };
                    let add = 2 * coefficient;
                    let half = 1usize << bit;
                    for value in 0..half {
                        table[value + half] = (table[value] as i32 + add) as i16;
                    }
                }

                let offset = (filter * TABLE_GROUPS + group) * TABLE_ENTRIES;
                self.tables[offset..offset + TABLE_ENTRIES].copy_from_slice(&table);
            }
        }
    }

    pub fn predict(&self, header: &FrameHeader, channel: usize, bit_index: usize) -> (u32, u8) {
        let byte_index = (bit_index >> 3) as u32;
        let filter_segment = segment_index(
            &header.filter_seg.start[channel],
            header.filter_seg.nr[channel],
            byte_index,
        );
        let filter = header.filter_map.element[channel][filter_segment] as usize;
        let pred_order = header.filters.pred_order[filter] as usize;
        let groups = (pred_order + 7) / 8;

        let mut z_acc = 0i32;
        for group in 0..groups {
            let history_byte = if group < 8 {
                (self.hist_lo[channel] >> (group * 8)) as u8
            } else {
                (self.hist_hi[channel] >> ((group - 8) * 8)) as u8
            };
            let offset = (filter * TABLE_GROUPS + group) * TABLE_ENTRIES;
            z_acc += self.tables[offset + history_byte as usize] as i32;
        }

        // The int16 truncation is normative and load-bearing for bit-exactness.
        let z = z_acc as i16;
        let sign = u8::from(z >= 0);
        let magnitude = if z < 0 { -(z as i32) } else { z as i32 };

        let probability = if header.half_prob[channel] && bit_index < pred_order {
            128
        } else {
            let ptable_segment = segment_index(
                &header.ptable_seg.start[channel],
                header.ptable_seg.nr[channel],
                byte_index,
            );
            let ptable = header.ptable_map.element[channel][ptable_segment] as usize;
            let length = header.ptables.len[ptable] as usize;
            let index = ((magnitude >> 3) as usize).min(length - 1);
            header.ptables.p[ptable][index] as u32
        };

        (probability, sign)
    }

    pub fn commit(&mut self, channel: usize, decoded: u8, sign: u8) -> u8 {
        let bit = decoded ^ sign;
        self.hist_hi[channel] = (self.hist_hi[channel] << 1) | (self.hist_lo[channel] >> 63);
        self.hist_lo[channel] = (self.hist_lo[channel] << 1) | bit as u64;
        bit
    }
}

fn segment_index(starts: &[u32; MAX_SEGMENTS + 1], nr: u8, byte_index: u32) -> usize {
    let nr = nr as usize;
    for segment in 0..nr {
        if byte_index < starts[segment + 1] {
            return segment;
        }
    }
    nr.saturating_sub(1)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn simple_header(pred_order: usize, coef: &[i16]) -> FrameHeader {
        let mut header = FrameHeader::default();
        header.filter_seg.nr[0] = 1;
        header.filter_seg.start[0][0] = 0;
        header.filter_seg.start[0][1] = 1_000_000;
        header.ptable_seg = header.filter_seg;
        header.filter_map.nr_elements = 1;
        header.ptable_map.nr_elements = 1;
        header.filters.nr = 1;
        header.filters.pred_order[0] = pred_order as u8;
        for (index, &value) in coef.iter().enumerate() {
            header.filters.coef[0][index] = value;
        }
        header.ptables.nr = 1;
        header.ptables.len[0] = 64;
        header.ptables.p[0] = [64; 64];
        header
    }

    fn naive_z(history_lo: u64, history_hi: u64, coef: &[i16], pred_order: usize) -> i16 {
        let mut sum = 0i32;
        for tap in 0..pred_order {
            let bit = if tap < 64 {
                (history_lo >> tap) & 1
            } else {
                (history_hi >> (tap - 64)) & 1
            };
            let signed = if bit == 1 { 1 } else { -1 };
            sum += signed * coef[tap] as i32;
        }
        sum as i16
    }

    #[test]
    fn table_predictor_matches_naive_predictor() {
        let coef: Vec<i16> = (0..128)
            .map(|index| ((index * 37 % 511) as i32 - 255) as i16)
            .collect();
        let header = simple_header(128, &coef);
        let mut model = SourceModel::new();
        model.reset(&header);

        for seed in 0..64u64 {
            model.hist_lo[0] = seed.wrapping_mul(0x9E37_79B9_7F4A_7C15);
            model.hist_hi[0] = seed.rotate_left(17);
            for bit_index in [0usize, 1, 7, 8, 63, 64, 127, 128, 1023] {
                let (_, sign) = model.predict(&header, 0, bit_index);
                let history_lo = model.hist_lo[0];
                let history_hi = model.hist_hi[0];
                // Use the same history orientation as the table predictor.
                let expected = (naive_z(history_lo, history_hi, &coef, 128) >= 0) as u8;
                assert_eq!(sign, expected);
            }
        }
    }
}
