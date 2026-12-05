//! Thin FFI wrapper around `libfonitas_core`.
//! Entitlement decisions stay in the native library.

use libloading::{Library, Symbol};
use std::ffi::CString;
use std::os::raw::{c_char, c_int};
use std::path::Path;
use std::sync::Arc;

/// C-ABI status code from `include/fonitas_core.h`.
#[repr(i32)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Status {
    Ok = 0,
    InvalidArg = -1,
    CryptoFail = -2,
    Expired = -3,
    ClockRollback = -4,
    MachineMismatch = -5,
    Network = -6,
    Storage = -7,
    InternalPanic = -99,
}

impl Status {
    pub fn from_code(code: i32) -> Self {
        match code {
            0 => Self::Ok,
            -1 => Self::InvalidArg,
            -2 => Self::CryptoFail,
            -3 => Self::Expired,
            -4 => Self::ClockRollback,
            -5 => Self::MachineMismatch,
            -6 => Self::Network,
            -7 => Self::Storage,
            _ => Self::InternalPanic,
        }
    }

    pub fn message(self) -> &'static str {
        match self {
            Self::Ok => "fonitas: ok",
            Self::InvalidArg => "fonitas: invalid argument",
            Self::CryptoFail => "fonitas: cryptographic verification failed",
            Self::Expired => "fonitas: lease expired",
            Self::ClockRollback => "fonitas: clock rollback detected",
            Self::MachineMismatch => "fonitas: machine fingerprint mismatch",
            Self::Network => "fonitas: network error",
            Self::Storage => "fonitas: secure storage error",
            Self::InternalPanic => "fonitas: internal panic",
        }
    }
}

impl std::fmt::Display for Status {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(self.message())
    }
}

impl std::error::Error for Status {}

/// License tier from `fonitas_get_tier`.
#[repr(i32)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Tier {
    None = 0,
    Lite = 1,
    Pro = 2,
    Premium = 3,
    Ultra = 4,
}

impl Tier {
    pub fn from_code(code: i32) -> Self {
        match code {
            1 => Self::Lite,
            2 => Self::Pro,
            3 => Self::Premium,
            4 => Self::Ultra,
            _ => Self::None,
        }
    }
}

type InitFn = unsafe extern "C" fn(*const c_char, *const c_char) -> c_int;
type ActivateFn = unsafe extern "C" fn(*const c_char) -> c_int;
type ValidFn = unsafe extern "C" fn() -> bool;
type TierFn = unsafe extern "C" fn() -> c_int;
type FeatureFn = unsafe extern "C" fn(*const c_char) -> bool;
type StatusFn = unsafe extern "C" fn() -> c_int;

struct Symbols {
    _lib: Library,
    init: InitFn,
    activate: ActivateFn,
    refresh: StatusFn,
    is_valid: ValidFn,
    get_tier: TierFn,
    has_feature: FeatureFn,
    sync_jwks: StatusFn,
    deactivate: StatusFn,
}

impl Symbols {
    unsafe fn load(path: &Path) -> Result<Self, String> {
        let lib = Library::new(path).map_err(|e| e.to_string())?;
        let init: Symbol<InitFn> = lib.get(b"fonitas_init\0").map_err(|e| e.to_string())?;
        let activate: Symbol<ActivateFn> =
            lib.get(b"fonitas_activate\0").map_err(|e| e.to_string())?;
        let refresh: Symbol<StatusFn> =
            lib.get(b"fonitas_refresh\0").map_err(|e| e.to_string())?;
        let is_valid: Symbol<ValidFn> =
            lib.get(b"fonitas_is_valid\0").map_err(|e| e.to_string())?;
        let get_tier: Symbol<TierFn> =
            lib.get(b"fonitas_get_tier\0").map_err(|e| e.to_string())?;
        let has_feature: Symbol<FeatureFn> =
            lib.get(b"fonitas_has_feature\0").map_err(|e| e.to_string())?;
        let sync_jwks: Symbol<StatusFn> =
            lib.get(b"fonitas_sync_jwks\0").map_err(|e| e.to_string())?;
        let deactivate: Symbol<StatusFn> =
            lib.get(b"fonitas_deactivate\0").map_err(|e| e.to_string())?;
        Ok(Self {
            init: *init,
            activate: *activate,
            refresh: *refresh,
            is_valid: *is_valid,
            get_tier: *get_tier,
            has_feature: *has_feature,
            sync_jwks: *sync_jwks,
            deactivate: *deactivate,
            _lib: lib,
        })
    }
}

/// Thin client over the process-wide native runtime.
/// A second [`Client::init`] replaces that runtime for the whole process.
pub struct Client {
    symbols: Arc<Symbols>,
}

impl Client {
    pub fn open(lib_path: impl AsRef<Path>) -> Result<Self, String> {
        let symbols = unsafe { Symbols::load(lib_path.as_ref())? };
        Ok(Self {
            symbols: Arc::new(symbols),
        })
    }

    pub fn init(&self, app_slug: &str, storage_dir: &str) -> Result<(), Status> {
        let slug = CString::new(app_slug).map_err(|_| Status::InvalidArg)?;
        let dir = CString::new(storage_dir).map_err(|_| Status::InvalidArg)?;
        check(unsafe { (self.symbols.init)(slug.as_ptr(), dir.as_ptr()) })
    }

    pub fn activate(&self, license_code: &str) -> Result<(), Status> {
        let code = CString::new(license_code).map_err(|_| Status::InvalidArg)?;
        check(unsafe { (self.symbols.activate)(code.as_ptr()) })
    }

    pub fn refresh(&self) -> Result<(), Status> {
        check(unsafe { (self.symbols.refresh)() })
    }

    pub fn is_valid(&self) -> bool {
        unsafe { (self.symbols.is_valid)() }
    }

    pub fn get_tier(&self) -> Tier {
        Tier::from_code(unsafe { (self.symbols.get_tier)() })
    }

    pub fn has_feature(&self, feature_key: &str) -> bool {
        let Ok(key) = CString::new(feature_key) else {
            return false;
        };
        unsafe { (self.symbols.has_feature)(key.as_ptr()) }
    }

    pub fn sync_jwks(&self) -> Result<(), Status> {
        check(unsafe { (self.symbols.sync_jwks)() })
    }

    pub fn deactivate(&self) -> Result<(), Status> {
        check(unsafe { (self.symbols.deactivate)() })
    }
}

fn check(code: i32) -> Result<(), Status> {
    if code == 0 {
        Ok(())
    } else {
        Err(Status::from_code(code))
    }
}
