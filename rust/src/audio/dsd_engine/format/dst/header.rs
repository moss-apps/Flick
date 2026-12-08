//! DST frame header parsing (ISO/IEC 14496-3, 10.6.2.1).

use anyhow::{bail, Context, Result};

use super::bitreader::BitReader;

pub const MAX_CHANNELS: usize = 6;
pub const MAX_ELEMENTS: usize = MAX_CHANNELS * 2;
pub const MAX_FILTER_SEGMENTS: usize = 4;
pub const MAX_PTABLE_SEGMENTS: usize = 8;
pub const MAX_SEGMENTS: usize = MAX_PTABLE_SEGMENTS;
pub const MAX_PRED_ORDER: usize = 128;
pub const MAX_PTABLE_LEN: usize = 64;

const MIN_FILTER_SEGMENT_LEN: u32 = 128;
const MIN_PTABLE_SEGMENT_LEN: u32 = 4;

const CCPC_EIGHTHS: [[i32; 3]; 3] = [[-8, 0, 0], [-16, 8, 0], [-9, -5, 6]];
const PCPC: [[i32; 3]; 3] = [[-1, 0, 0], [-2, 1, 0], [-3, 3, -1]];

#[derive(Clone, Copy)]
pub struct Segmentation {
    pub nr: [u8; MAX_CHANNELS],
    pub len: [[u32; MAX_SEGMENTS]; MAX_CHANNELS],
    pub start: [[u32; MAX_SEGMENTS + 1]; MAX_CHANNELS],
}

impl Default for Segmentation {
    fn default() -> Self {
        Self {
            nr: [0; MAX_CHANNELS],
            len: [[0; MAX_SEGMENTS]; MAX_CHANNELS],
            start: [[0; MAX_SEGMENTS + 1]; MAX_CHANNELS],
        }
    }
}

#[derive(Clone, Copy)]
pub struct Mapping {
    pub nr_elements: usize,
    pub element: [[u8; MAX_SEGMENTS]; MAX_CHANNELS],
}

impl Default for Mapping {
    fn default() -> Self {
        Self {
            nr_elements: 0,
            element: [[0; MAX_SEGMENTS]; MAX_CHANNELS],
        }
    }
}

pub struct FilterSet {
    pub nr: usize,
    pub pred_order: [u8; MAX_ELEMENTS],
    pub coef: [[i16; MAX_PRED_ORDER]; MAX_ELEMENTS],
}

impl Default for FilterSet {
    fn default() -> Self {
        Self {
            nr: 0,
            pred_order: [0; MAX_ELEMENTS],
            coef: [[0; MAX_PRED_ORDER]; MAX_ELEMENTS],
        }
    }
}

pub struct ProbabilityTables {
    pub nr: usize,
    pub len: [u8; MAX_ELEMENTS],
    pub p: [[u8; MAX_PTABLE_LEN]; MAX_ELEMENTS],
}

impl Default for ProbabilityTables {
    fn default() -> Self {
        Self {
            nr: 0,
            len: [0; MAX_ELEMENTS],
            p: [[0; MAX_PTABLE_LEN]; MAX_ELEMENTS],
        }
    }
}

pub struct FrameHeader {
    pub coded: bool,
    pub filter_seg: Segmentation,
    pub ptable_seg: Segmentation,
    pub filter_map: Mapping,
    pub ptable_map: Mapping,
    pub half_prob: [bool; MAX_CHANNELS],
    pub filters: FilterSet,
    pub ptables: ProbabilityTables,
}

impl Default for FrameHeader {
    fn default() -> Self {
        Self {
            coded: false,
            filter_seg: Segmentation::default(),
            ptable_seg: Segmentation::default(),
            filter_map: Mapping::default(),
            ptable_map: Mapping::default(),
            half_prob: [false; MAX_CHANNELS],
            filters: FilterSet::default(),
            ptables: ProbabilityTables::default(),
        }
    }
}

pub fn parse_header(
    reader: &mut BitReader<'_>,
    channels: usize,
    frame_length: u32,
) -> Result<FrameHeader> {
    if channels == 0 || channels > MAX_CHANNELS {
        bail!("DST channel count {channels} is outside the supported range");
    }
    if frame_length == 0 || frame_length > 196_608 {
        bail!("DST frame length {frame_length} is outside the supported range");
    }

    let mut header = FrameHeader::default();
    let processing_mode = reader.read_bit()?;
    if processing_mode == 0 {
        let _dst_x_bit = reader.read_bit()?;
        let reserved = reader.read_bits(6)?;
        if reserved != 0 {
            bail!("DST uncoded frame has non-zero reserved bits");
        }
        return Ok(header);
    }

    header.coded = true;

    let same_segmentation = reader.read_bit()? != 0;
    parse_filter_segmentation(reader, channels, frame_length, &mut header.filter_seg)?;
    if same_segmentation {
        header.ptable_seg = header.filter_seg;
    } else {
        let same_all = reader.read_bit()? != 0;
        if same_all {
            parse_channel_segmentation(
                reader,
                frame_length,
                MIN_PTABLE_SEGMENT_LEN,
                MAX_PTABLE_SEGMENTS,
                &mut header.ptable_seg,
                0,
            )?;
            copy_segmentation_channel(&mut header.ptable_seg, channels, MAX_PTABLE_SEGMENTS);
        } else {
            for ch in 0..channels {
                parse_channel_segmentation(
                    reader,
                    frame_length,
                    MIN_PTABLE_SEGMENT_LEN,
                    MAX_PTABLE_SEGMENTS,
                    &mut header.ptable_seg,
                    ch,
                )?;
            }
        }
    }

    let same_mapping = reader.read_bit()? != 0;
    if same_mapping && !same_segmentation {
        bail!("DST frame uses a shared mapping with separate segmentation");
    }
    header.filter_map = parse_mapping(reader, &header.filter_seg, channels, MAX_ELEMENTS)?;
    header.ptable_map = if same_mapping {
        header.filter_map
    } else {
        parse_mapping(reader, &header.ptable_seg, channels, MAX_ELEMENTS)?
    };

    for ch in 0..channels {
        header.half_prob[ch] = reader.read_bit()? != 0;
    }

    parse_filter_coef_sets(reader, &mut header.filters, header.filter_map.nr_elements)?;
    parse_probability_tables(reader, &mut header.ptables, header.ptable_map.nr_elements)?;

    Ok(header)
}

fn parse_filter_segmentation(
    reader: &mut BitReader<'_>,
    channels: usize,
    frame_length: u32,
    segmentation: &mut Segmentation,
) -> Result<()> {
    let same_all = reader.read_bit()? != 0;
    if same_all {
        parse_channel_segmentation(
            reader,
            frame_length,
            MIN_FILTER_SEGMENT_LEN,
            MAX_FILTER_SEGMENTS,
            segmentation,
            0,
        )?;
        copy_segmentation_channel(segmentation, channels, MAX_FILTER_SEGMENTS);
    } else {
        for ch in 0..channels {
            parse_channel_segmentation(
                reader,
                frame_length,
                MIN_FILTER_SEGMENT_LEN,
                MAX_FILTER_SEGMENTS,
                segmentation,
                ch,
            )?;
        }
    }
    Ok(())
}

fn parse_channel_segmentation(
    reader: &mut BitReader<'_>,
    frame_length: u32,
    min_segment_len: u32,
    max_segments: usize,
    segmentation: &mut Segmentation,
    channel: usize,
) -> Result<()> {
    let mut start = 0u32;
    let mut nr = 1usize;
    let mut resolution = None;

    loop {
        let end = reader.read_bit()? != 0;
        if end {
            break;
        }

        let resolution = match resolution {
            Some(value) => value,
            None => {
                let value = reader.read_bits(13)?;
                if value == 0 || value > frame_length.saturating_sub(min_segment_len) {
                    bail!("DST segmentation resolution {value} is out of range");
                }
                resolution = Some(value);
                value
            }
        };

        let remaining = frame_length
            .checked_sub(start)
            .ok_or_else(|| anyhow::anyhow!("DST segment start exceeds frame length"))?;
        if remaining < min_segment_len {
            bail!("DST segmentation has no room for a minimum-length segment");
        }
        if nr >= max_segments {
            bail!("DST segmentation has too many segments");
        }

        let range = ((remaining - min_segment_len) / resolution).max(1);
        let scaled_bits = bits_for_range(range);
        let scaled_length = reader.read_bits(scaled_bits)?;
        if scaled_length == 0 {
            bail!("DST segment scaled length is zero");
        }

        let segment_len = (resolution as u64)
            .checked_mul(scaled_length as u64)
            .context("DST segment length overflows")?;
        if segment_len < min_segment_len as u64
            || segment_len > (remaining - min_segment_len) as u64
        {
            bail!("DST segment length {segment_len} is out of range");
        }

        start = start
            .checked_add(segment_len as u32)
            .context("DST segment start overflows")?;
        segmentation.len[channel][nr - 1] = segment_len as u32;
        segmentation.start[channel][nr] = start;
        nr += 1;
    }

    let final_len = frame_length
        .checked_sub(start)
        .ok_or_else(|| anyhow::anyhow!("DST final segment start exceeds frame length"))?;
    // A single-segment channel is not split at all; the minimum applies to
    // segments created by the segmentation syntax.
    if nr > 1 && final_len < min_segment_len {
        bail!("DST final segment is shorter than the minimum segment length");
    }

    segmentation.len[channel][nr - 1] = final_len;
    segmentation.start[channel][nr] = frame_length;
    segmentation.nr[channel] = nr as u8;
    Ok(())
}

fn copy_segmentation_channel(
    segmentation: &mut Segmentation,
    channels: usize,
    max_segments: usize,
) {
    let first_nr = segmentation.nr[0];
    let first_len = segmentation.len[0];
    let first_start = segmentation.start[0];
    for ch in 1..channels {
        segmentation.nr[ch] = first_nr;
        segmentation.len[ch][..max_segments].copy_from_slice(&first_len[..max_segments]);
        segmentation.start[ch][..=max_segments].copy_from_slice(&first_start[..=max_segments]);
    }
}

fn parse_mapping(
    reader: &mut BitReader<'_>,
    segmentation: &Segmentation,
    channels: usize,
    max_elements: usize,
) -> Result<Mapping> {
    let same_all = reader.read_bit()? != 0;
    let mut mapping = Mapping::default();

    if same_all {
        parse_mapping_channel(reader, segmentation, 0, max_elements, &mut mapping)?;
        for ch in 1..channels {
            if segmentation.nr[ch] != segmentation.nr[0] {
                bail!("DST shared mapping has different channel segment counts");
            }
            mapping.element[ch] = mapping.element[0];
        }
    } else {
        for ch in 0..channels {
            parse_mapping_channel(reader, segmentation, ch, max_elements, &mut mapping)?;
        }
    }

    if mapping.nr_elements == 0 || mapping.nr_elements > max_elements {
        bail!("DST mapping element count is out of range");
    }
    Ok(mapping)
}

fn parse_mapping_channel(
    reader: &mut BitReader<'_>,
    segmentation: &Segmentation,
    channel: usize,
    max_elements: usize,
    mapping: &mut Mapping,
) -> Result<()> {
    for segment in 0..segmentation.nr[channel] as usize {
        let bits = bits_for_element(mapping.nr_elements);
        let element = if bits == 0 {
            0
        } else {
            reader.read_bits(bits)? as usize
        };
        if element > mapping.nr_elements {
            bail!("DST mapping element {element} exceeds the current element count");
        }
        if element == mapping.nr_elements {
            mapping.nr_elements += 1;
            if mapping.nr_elements > max_elements {
                bail!("DST mapping has too many elements");
            }
        }
        mapping.element[channel][segment] = element as u8;
    }
    Ok(())
}

fn parse_filter_coef_sets(
    reader: &mut BitReader<'_>,
    filters: &mut FilterSet,
    count: usize,
) -> Result<()> {
    if count == 0 || count > MAX_ELEMENTS {
        bail!("DST filter count is out of range");
    }
    filters.nr = count;

    for filter in 0..count {
        let pred_order = reader.read_bits(7)? as usize + 1;
        if pred_order == 0 || pred_order > MAX_PRED_ORDER {
            bail!("DST predictor order is out of range");
        }
        filters.pred_order[filter] = pred_order as u8;

        let coded = reader.read_bit()? != 0;
        if !coded {
            for tap in 0..pred_order {
                filters.coef[filter][tap] = read_coefficient(reader)?;
            }
            continue;
        }

        let method = reader.read_bits(2)? as usize;
        if method >= 3 {
            bail!("DST filter coefficient method is reserved");
        }
        let order = method + 1;
        if order >= pred_order {
            bail!("DST coded filter prediction order is not smaller than the predictor order");
        }

        for tap in 0..order {
            filters.coef[filter][tap] = read_coefficient(reader)?;
        }

        let lsb_size = reader.read_bits(3)? as usize;
        if lsb_size > 6 {
            bail!("DST filter coefficient LSB size is out of range");
        }

        for tap in order..pred_order {
            let run = read_unary(reader)?;
            if run > 1_000_000 {
                bail!("DST filter coefficient run is unreasonably long");
            }
            let lsbs = if lsb_size == 0 {
                0
            } else {
                reader.read_bits(lsb_size)? as i32
            };
            let mut delta = ((run as i32) << lsb_size) | lsbs;
            if delta != 0 && reader.read_bit()? != 0 {
                delta = -delta;
            }

            let mut predicted_eighths = 0i32;
            for (offset, &weight) in CCPC_EIGHTHS[method].iter().enumerate().take(order) {
                predicted_eighths += weight * filters.coef[filter][tap - offset - 1] as i32;
            }
            let value = if predicted_eighths >= 0 {
                delta - (predicted_eighths + 4) / 8
            } else {
                delta + (-predicted_eighths + 3) / 8
            };
            if !(-256..=255).contains(&value) {
                bail!("DST filter coefficient is out of range");
            }
            filters.coef[filter][tap] = value as i16;
        }
    }

    Ok(())
}

fn parse_probability_tables(
    reader: &mut BitReader<'_>,
    ptables: &mut ProbabilityTables,
    count: usize,
) -> Result<()> {
    if count == 0 || count > MAX_ELEMENTS {
        bail!("DST probability-table count is out of range");
    }
    ptables.nr = count;

    for table in 0..count {
        let len = reader.read_bits(6)? as usize + 1;
        if len == 0 || len > MAX_PTABLE_LEN {
            bail!("DST probability-table length is out of range");
        }
        ptables.len[table] = len as u8;

        if len == 1 {
            ptables.p[table][0] = 128;
            continue;
        }

        let coded = reader.read_bit()? != 0;
        if !coded {
            for entry in 0..len {
                ptables.p[table][entry] = read_probability(reader)?;
            }
            continue;
        }

        let method = reader.read_bits(2)? as usize;
        if method >= 3 {
            bail!("DST probability-table method is reserved");
        }
        let order = method + 1;
        if order >= len {
            bail!("DST coded probability-table order is not smaller than the table length");
        }

        for entry in 0..order {
            ptables.p[table][entry] = read_probability(reader)?;
        }

        let lsb_size = reader.read_bits(3)? as usize;
        if lsb_size > 4 {
            bail!("DST probability-table LSB size is out of range");
        }

        for entry in order..len {
            let run = read_unary(reader)?;
            if run > 1_000_000 {
                bail!("DST probability-table run is unreasonably long");
            }
            let lsbs = if lsb_size == 0 {
                0
            } else {
                reader.read_bits(lsb_size)? as i32
            };
            let mut delta = ((run as i32) << lsb_size) | lsbs;
            if delta != 0 && reader.read_bit()? != 0 {
                delta = -delta;
            }

            let mut predicted = 0i32;
            for (offset, &weight) in PCPC[method].iter().enumerate().take(order) {
                predicted += weight * ptables.p[table][entry - offset - 1] as i32;
            }
            let value = delta - predicted;
            if !(1..=128).contains(&value) {
                bail!("DST probability-table entry is out of range");
            }
            ptables.p[table][entry] = value as u8;
        }
    }

    Ok(())
}

fn read_coefficient(reader: &mut BitReader<'_>) -> Result<i16> {
    let value = reader.read_signed(9)?;
    if !(-256..=255).contains(&value) {
        bail!("DST filter coefficient is out of range");
    }
    Ok(value as i16)
}

fn read_probability(reader: &mut BitReader<'_>) -> Result<u8> {
    let value = reader.read_bits(7)? as i32 + 1;
    if !(1..=128).contains(&value) {
        bail!("DST probability-table entry is out of range");
    }
    Ok(value as u8)
}

fn read_unary(reader: &mut BitReader<'_>) -> Result<u32> {
    let mut count = 0u32;
    while reader.read_bit()? == 0 {
        count = count
            .checked_add(1)
            .ok_or_else(|| anyhow::anyhow!("DST unary code overflows"))?;
        if count > 1_000_000 {
            bail!("DST unary code is unreasonably long");
        }
    }
    Ok(count)
}

fn bits_for_range(range: u32) -> usize {
    if range <= 1 {
        1
    } else {
        (u32::BITS - range.leading_zeros()) as usize
    }
}

fn bits_for_element(nr_elements: usize) -> usize {
    if nr_elements == 0 {
        0
    } else {
        (usize::BITS - nr_elements.leading_zeros()) as usize
    }
}
