use axum::{
    http::{header, StatusCode, Uri},
    response::{IntoResponse, Response},
};

fn asset_for_path(path: &str) -> Option<(&'static [u8], &'static str)> {
    match path {
        "" | "/" | "/index.html" => Some((include_bytes!("../static/index.html"), "text/html; charset=utf-8")),
        "/manifest.json" => Some((include_bytes!("../static/manifest.json"), "application/manifest+json")),
        "/icon.svg" => Some((include_bytes!("../static/icon.svg"), "image/svg+xml")),
        "/icon-192.png" => Some((include_bytes!("../static/icon-192.png"), "image/png")),
        "/icon-512.png" => Some((include_bytes!("../static/icon-512.png"), "image/png")),
        "/icon-maskable.png" => Some((include_bytes!("../static/icon-maskable.png"), "image/png")),
        "/apple-touch-icon.png" => Some((include_bytes!("../static/apple-touch-icon.png"), "image/png")),
        "/favicon.ico" => Some((include_bytes!("../static/favicon.ico"), "image/x-icon")),
        "/css/glass.css" => Some((include_bytes!("../static/css/glass.css"), "text/css; charset=utf-8")),
        "/js/api.js" => Some((include_bytes!("../static/js/api.js"), "application/javascript; charset=utf-8")),
        "/js/components.js" => Some((include_bytes!("../static/js/components.js"), "application/javascript; charset=utf-8")),
        "/js/pages_core.js" => Some((include_bytes!("../static/js/pages_core.js"), "application/javascript; charset=utf-8")),
        "/js/pages_planning.js" => Some((include_bytes!("../static/js/pages_planning.js"), "application/javascript; charset=utf-8")),
        "/js/pages_features.js" => Some((include_bytes!("../static/js/pages_features.js"), "application/javascript; charset=utf-8")),
        "/js/pages_modes.js" => Some((include_bytes!("../static/js/pages_modes.js"), "application/javascript; charset=utf-8")),
        "/js/app.js" => Some((include_bytes!("../static/js/app.js"), "application/javascript; charset=utf-8")),
        _ => None,
    }
}

pub async fn serve_spa(uri: Uri) -> Response {
    let path = uri.path();
    let (bytes, mime) = asset_for_path(path).unwrap_or((
        include_bytes!("../static/index.html"),
        "text/html; charset=utf-8",
    ));
    (StatusCode::OK, [(header::CONTENT_TYPE, mime)], bytes).into_response()
}
