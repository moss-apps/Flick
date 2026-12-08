//! Bounded MSB-first bit reader used by DST frame headers and arithmetic data.

use anyhow::{bail, Result};

pub struct BitReader<'a> {
    data: &'a [u8],
    bit_pos: usize,
}

impl<'a> BitReader<'a> {
    pub fn new(data: &'a [u8]) -> Self {
        Self { data, bit_pos: 0 }
    }

    pub fn bit_position(&self) -> usize {
        self.bit_pos
    }

    pub fn byte_position(&self) -> usize {
        self.bit_pos / 8
    }

    pub fn read_bit(&mut self) -> Result<u8> {
        if self.bit_pos >= self.data.len() * 8 {
            bail!("truncated DST frame header");
        }
        let byte = self.data[self.bit_pos / 8];
        let bit = (byte >> (7 - (self.bit_pos & 7))) & 1;
        self.bit_pos += 1;
        Ok(bit)
    }

    /// Arithmetic-coded payloads are allowed to run past the end of the frame;
    /// the specification supplies zero bits from that point onward.
    pub fn read_bit_or_zero(&mut self) -> u8 {
        if self.bit_pos >= self.data.len() * 8 {
            self.bit_pos += 1;
            return 0;
        }
        self.read_bit().unwrap_or(0)
    }

    pub fn read_bits(&mut self, count: usize) -> Result<u32> {
        if count > 32 {
            bail!("DST bit reader cannot read more than 32 bits at once");
        }
        let mut value = 0u32;
        for _ in 0..count {
            value = (value << 1) | self.read_bit()? as u32;
        }
        Ok(value)
    }

    pub fn read_signed(&mut self, count: usize) -> Result<i32> {
        if count == 0 || count > 31 {
            bail!("invalid signed DST field width");
        }
        let value = self.read_bits(count)? as i32;
        let sign_bit = 1i32 << (count - 1);
        if value & sign_bit != 0 {
            Ok(value - (1i32 << count))
        } else {
            Ok(value)
        }
    }

    pub fn align_to_byte(&mut self) {
        let remainder = self.bit_pos & 7;
        if remainder != 0 {
            self.bit_pos += 8 - remainder;
        }
    }

    pub fn byte_slice(&self, len: usize) -> Result<&'a [u8]> {
        let start = self.byte_position();
        let end = start
            .checked_add(len)
            .ok_or_else(|| anyhow::anyhow!("DST byte range overflows"))?;
        if end > self.data.len() {
            bail!("truncated DST frame payload");
        }
        Ok(&self.data[start..end])
    }
}
