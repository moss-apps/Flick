//! DST arithmetic decoder (ISO/IEC 14496-3, Table 10.23).

use anyhow::{bail, Result};

use super::bitreader::BitReader;

const A_INIT: u32 = 0x0FFF;
const A_MIN: u32 = 0x0800;
const C_MASK: u32 = 0x0FFF;

pub struct ArithDecoder {
    a: u32,
    c: u32,
}

impl ArithDecoder {
    pub fn init(reader: &mut BitReader<'_>) -> Result<Self> {
        let leading = reader.read_bit()?;
        if leading != 0 {
            bail!("DST arithmetic-coded data starts with a non-zero bit");
        }

        let mut c = 0u32;
        for _ in 0..12 {
            c = (c << 1) | reader.read_bit()? as u32;
        }

        Ok(Self {
            a: A_INIT,
            c: c & C_MASK,
        })
    }

    /// Decode one binary symbol with the supplied probability.
    ///
    /// `p` is the probability of the zero symbol in 1..=128.
    /// Renormalization bits come from the reader; the specification supplies
    /// zero bits after the end of the coded payload.
    pub fn decode_bit_from(&mut self, p: u32, reader: &mut BitReader<'_>) -> u8 {
        debug_assert!((1..=128).contains(&p));
        let k = (self.a >> 8) | ((self.a >> 7) & 1);
        let q = k * p;
        let a_minus_q = self.a - q;

        let symbol;
        if self.c >= a_minus_q {
            symbol = 1;
            self.c -= a_minus_q;
            self.a = q;
        } else {
            symbol = 0;
            self.a = a_minus_q;
        }

        while self.a < A_MIN {
            self.a = (self.a << 1) & C_MASK;
            self.c = ((self.c << 1) | reader.read_bit_or_zero() as u32) & C_MASK;
        }

        symbol
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_nonzero_leading_bit() {
        let data = [0x80, 0x00];
        let mut reader = BitReader::new(&data);
        assert!(ArithDecoder::init(&mut reader).is_err());
    }

    #[test]
    fn initializes_from_leading_zero_plus_twelve_bits() {
        // 0 followed by 0xFFF.
        let data = [0x7F, 0xF8];
        let mut reader = BitReader::new(&data);
        let decoder = ArithDecoder::init(&mut reader).expect("valid init");
        assert_eq!(decoder.a, 0x0FFF);
        assert_eq!(decoder.c, 0x0FFF);
    }
}
