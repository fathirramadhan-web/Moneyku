use crate::actions::dispatch_action;
use crate::store::AppState;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::PathBuf;
use std::sync::OnceLock;

static FFI_STATE: OnceLock<AppState> = OnceLock::new();

#[no_mangle]
pub extern "C" fn moneyku_init(data_dir: *const c_char) -> i32 {
    let dir = if data_dir.is_null() {
        "data".to_string()
    } else {
        unsafe { CStr::from_ptr(data_dir) }
            .to_string_lossy()
            .into_owned()
    };
    let path = PathBuf::from(dir).join("moneyku.json");
    let _ = FFI_STATE.get_or_init(|| AppState::load_or_seed(path));
    0
}

#[no_mangle]
pub extern "C" fn moneyku_call(action: *const c_char, payload: *const c_char) -> *mut c_char {
    let act = if action.is_null() {
        ""
    } else {
        unsafe { CStr::from_ptr(action) }.to_str().unwrap_or("")
    };
    let body = if payload.is_null() {
        "{}"
    } else {
        unsafe { CStr::from_ptr(payload) }.to_str().unwrap_or("{}")
    };

    let state = FFI_STATE.get_or_init(|| AppState::load_or_seed(PathBuf::from("data/moneyku.json")));
    let result = match dispatch_action(state, act, body) {
        Ok(val) => serde_json::json!({ "ok": true, "data": val }).to_string(),
        Err(err) => serde_json::json!({ "ok": false, "error": err }).to_string(),
    };
    CString::new(result)
        .unwrap_or_else(|_| CString::new("{\"ok\":false,\"error\":\"null byte\"}").unwrap())
        .into_raw()
}

#[no_mangle]
pub extern "C" fn moneyku_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_ffi_dispatch_roundtrip() {
        let dir = std::env::temp_dir().join("moneyku_ffi_test");
        let _ = std::fs::remove_dir_all(&dir);
        let c_dir = CString::new(dir.to_string_lossy().as_bytes()).unwrap();
        assert_eq!(moneyku_init(c_dir.as_ptr()), 0);

        let c_act = CString::new("get_state").unwrap();
        let c_pay = CString::new("{\"mode\":\"personal\"}").unwrap();
        let raw = moneyku_call(c_act.as_ptr(), c_pay.as_ptr());
        let resp = unsafe { CStr::from_ptr(raw) }.to_str().unwrap().to_string();
        moneyku_free_string(raw);

        let v: serde_json::Value = serde_json::from_str(&resp).unwrap();
        assert_eq!(v["ok"], true);
        assert_eq!(v["data"]["db"]["wallets"].as_array().unwrap().len(), 0);
        assert_eq!(v["data"]["db"]["transactions"].as_array().unwrap().len(), 0);
        assert!(!v["data"]["db"]["categories"].as_array().unwrap().is_empty());
    }
}
