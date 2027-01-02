//! UAC2 device metadata shared between the engine core and adapters.

#[derive(Debug, Clone)]
pub struct Uac2DeviceInfo {
    pub vendor_id: u16,
    pub product_id: u16,
    pub serial: Option<String>,
    pub product_name: String,
    pub manufacturer: String,
    pub device_name: Option<String>,
}
