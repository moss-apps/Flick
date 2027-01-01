//! Custom USB Audio Class 1.0 / 2.0 (UAC2) support for DAC/AMP detection and direct playback paths.

// ponytail: feature in progress, not all public API is wired yet
#![allow(dead_code)]

#[cfg(all(feature = "uac2", target_os = "android"))]
mod android_direct;
#[cfg(feature = "uac2")]
mod app_router_pcm;
#[cfg(feature = "uac2")]
mod audio_format;
#[cfg(feature = "uac2")]
mod audio_pipeline;
#[cfg(feature = "uac2")]
mod audio_sink;
#[cfg(feature = "uac2")]
mod backend;
#[cfg(feature = "uac2")]
mod capabilities;
#[cfg(feature = "uac2")]
mod compatibility;
#[cfg(feature = "uac2")]
mod connection_manager;
#[cfg(feature = "uac2")]
pub mod constants;
#[cfg(all(test, feature = "uac2"))]
mod control_requests;
#[cfg(feature = "uac2")]
mod descriptors;
#[cfg(feature = "uac2")]
mod device;
#[cfg(feature = "uac2")]
mod device_classifier;
#[cfg(feature = "uac2")]
mod device_enumeration;
#[cfg(feature = "uac2")]
mod device_info_extractor;
#[cfg(feature = "uac2")]
mod direct_verification;
#[cfg(feature = "uac2")]
mod endpoint;
#[cfg(feature = "uac2")]
pub(crate) mod error;
#[cfg(feature = "uac2")]
mod error_recovery;
#[cfg(feature = "uac2")]
mod fallback_handler;
#[cfg(feature = "uac2")]
mod format_negotiation;
#[cfg(feature = "uac2")]
mod iso_completion_diagnostics;
#[cfg(feature = "uac2")]
pub(crate) mod iso_packet_scheduler;
#[cfg(feature = "uac2")]
mod iso_packet_validation;
#[cfg(feature = "uac2")]
mod iso_transport_loss;
#[cfg(feature = "uac2")]
mod logging;
#[cfg(feature = "uac2")]
mod payload_audit_latch;
#[cfg(feature = "uac2")]
mod pcm_wire;
#[cfg(feature = "uac2")]
mod quirk;
#[cfg(all(feature = "uac2", any(target_os = "android", test)))]
mod rate_policy;
#[cfg(feature = "uac2")]
mod registry;
#[cfg(feature = "uac2")]
mod ring_buffer;
#[cfg(feature = "uac2")]
mod stream_config;
#[cfg(feature = "uac2")]
mod stream_setup;
#[cfg(feature = "uac2")]
mod transfer;
#[cfg(feature = "uac2")]
mod transfer_buffer;
#[cfg(feature = "uac2")]
mod transfer_manager;
#[cfg(feature = "uac2")]
mod uac_version;
#[cfg(feature = "uac2")]
mod volume_control;

#[cfg(all(test, feature = "uac2"))]
mod tests;

#[cfg(all(feature = "uac2", target_os = "android"))]
pub use android_direct::{
    android_app_router_status_json, android_direct_cached_hardware_mute,
    android_direct_cached_hardware_volume, android_direct_debug_state,
    android_direct_hardware_volume_generation, android_direct_hardware_volume_slider_floor,
    android_direct_has_hardware_volume_control, android_direct_output_signature,
    android_direct_preferred_sample_rate, android_direct_queue_hardware_volume_restore,
    android_direct_set_hardware_mute, android_direct_set_hardware_volume,
    android_direct_usb_enabled, android_direct_verify_hardware_volume_health,
    clear_android_usb_device, create_android_usb_backend, force_release_usb_session,
    is_android_app_router_active, is_usb_session_active, mark_android_usb_fallback,
    push_android_app_router_pcm, register_android_usb_device, set_android_direct_usb_enabled,
    set_android_usb_lock_enabled, set_android_usb_playback_format,
    set_android_usb_playback_format_pinned, start_android_app_router, stop_android_app_router,
    validate_android_direct_request, wait_for_android_usb_session_stop, AndroidDirectUsbBackend,
    AndroidDirectUsbDebugState, AndroidDirectUsbDevice,
};
#[cfg(all(feature = "uac2", target_os = "android"))]
pub(crate) use android_direct::{
    android_direct_pcm_passthrough, android_direct_playback_format, android_direct_volume_only,
    capture_usb_idle_resume, forget_usb_idle_resume, has_usb_idle_resume,
    negotiate_android_direct_output_sample_rate, owns_usb_idle_resume,
    preview_android_direct_output_sample_rate, set_android_usb_pcm_passthrough,
    set_android_usb_volume_only, with_live_usb_idle_resume, with_live_usb_reconnect,
};
#[cfg(feature = "uac2")]
pub use audio_format::{
    AudioFormat, BitDepth, ChannelConfig, FormatNegotiator, FormatType, SampleRate,
};
#[cfg(feature = "uac2")]
pub use audio_pipeline::{
    AudioPipeline, BitDepthConverter, FormatConverter, PassthroughConverter, SampleRateConverter,
};
#[cfg(feature = "uac2")]
pub use audio_sink::Uac2AudioSink;
#[cfg(feature = "uac2")]
pub use backend::Uac2Backend;
#[cfg(feature = "uac2")]
pub use capabilities::{
    CapabilityDetector, ControlCapabilities, DeviceCapabilities, DeviceType, FormatMatcher,
    PowerCapabilities,
};
#[cfg(feature = "uac2")]
pub use compatibility::{
    AltSettingRef, AsInterfaceInfo, DsdAltSettingRef, EndpointInfo, GenericUsbAudioDevice,
};
#[cfg(feature = "uac2")]
pub use connection_manager::{ConnectionManager, ConnectionState};
#[cfg(feature = "uac2")]
pub use descriptors::{
    parse_ac_descriptor, parse_ac_interface_header, parse_ac_interface_header_v1,
    parse_as_descriptor, parse_as_general_descriptor, parse_as_interface_general,
    parse_clock_multiplier, parse_clock_selector, parse_clock_source, parse_effect_unit,
    parse_endpoint_specific, parse_extension_unit, parse_feature_unit, parse_format_type_i,
    parse_format_type_ii, parse_format_type_iii, parse_iad, parse_input_terminal, parse_mixer_unit,
    parse_output_terminal, parse_processing_unit, parse_selector_unit, AcInterfaceHeader,
    AcInterfaceHeaderV1, AcInterfaceHeaderV2, AsInterfaceGeneral, AsInterfaceGeneralV1,
    AsInterfaceGeneralV2, AudioControlDescriptor, AudioControlParser, AudioStreamingDescriptor,
    AudioStreamingParser, ClockMultiplier, ClockSelector, ClockSource, ClockType,
    DescriptorFactory, DescriptorIter, DescriptorKind, DescriptorParser, EffectUnit,
    EndpointSpecific, ExtensionUnit, FeatureUnit, FeatureUnitBuilder, FormatTypeI,
    FormatTypeIBuilder, FormatTypeII, FormatTypeIIBuilder, FormatTypeIII, Iad, InputTerminal,
    MixerUnit, OutputTerminal, ProcessingUnit, SelectorUnit,
};
#[cfg(feature = "uac2")]
pub use device::{DeviceIdentification, DeviceInfo, DeviceMetadata, Uac2Device};
#[cfg(feature = "uac2")]
pub use device_classifier::{
    AudioRequirements, DeviceClassifier, DeviceMatchingLogic, FormatClass, PowerClass,
};
#[cfg(feature = "uac2")]
pub use device_enumeration::enumerate_uac2_devices;
#[cfg(feature = "uac2")]
pub use device_info_extractor::{DeviceInfoExtractor, StringDescriptorCache};
#[cfg(feature = "uac2")]
pub use error::Uac2Error;
#[cfg(feature = "uac2")]
pub use error_recovery::{ErrorRecovery, ReconnectionManager, Recoverable, RecoveryStrategy};
#[cfg(feature = "uac2")]
pub use fallback_handler::{FallbackAudioOutput, FallbackHandler};
#[cfg(feature = "uac2")]
pub use format_negotiation::{
    FormatMismatchHandler, FormatNegotiationEngine, FormatNegotiationStrategy,
};
#[cfg(feature = "uac2")]
pub use logging::{init_logging, LogConfig, LogContext, LogLevel};
#[cfg(feature = "uac2")]
pub use pcm_wire::DsdTransportMode;
#[cfg(feature = "uac2")]
pub use quirk::{QuirkDatabase, UsbAudioQuirk, QUIRK_DATABASE};
#[cfg(all(feature = "uac2", target_os = "android"))]
pub use rate_policy::AndroidDirectUsbPlaybackFormat;
#[cfg(all(feature = "uac2", target_os = "android"))]
pub(crate) use rate_policy::DirectUsbFormatRequest;
#[cfg(feature = "uac2")]
pub use registry::{DeviceKey, DeviceRegistry};
#[cfg(feature = "uac2")]
pub use ring_buffer::{AdaptiveBuffer, AudioBuffer, LockFreeRingBuffer, RingBuffer};
#[cfg(feature = "uac2")]
pub use stream_config::{FormatSelector, StreamConfig, StreamConfigBuilder};
#[cfg(feature = "uac2")]
pub use stream_setup::{StreamActivator, StreamSetup, StreamSetupBuilder};
#[cfg(feature = "uac2")]
pub use transfer::{
    IsochronousTransfer, TransferContext, TransferError, TransferStats, TransferStatus,
    TransferSynchronizer,
};
#[cfg(feature = "uac2")]
pub use transfer_buffer::{BufferManager, BufferPool, TransferBuffer};
#[cfg(feature = "uac2")]
pub use transfer_manager::{TransferManager, TransferRecovery};
#[cfg(feature = "uac2")]
pub use uac_version::UacVersion;
