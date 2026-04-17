use moneyku_core::actions;
use moneyku_core::finance;
use moneyku_core::models;
use moneyku_core::store;

mod embedded;
mod routes;

use axum::Router;
use std::path::PathBuf;
use tower_http::cors::CorsLayer;

#[tokio::main]
async fn main() {
    let data_dir = std::env::var("MONEYKU_DATA_DIR").unwrap_or_else(|_| "data".to_string());
    let data_file = PathBuf::from(data_dir).join("moneyku.json");
    let state = store::AppState::load_or_seed(data_file);

    let app = Router::new()
        .nest("/api", routes::api_router())
        .fallback(embedded::serve_spa)
        .layer(CorsLayer::permissive())
        .with_state(state);

    let addr = std::env::var("MONEYKU_ADDR").unwrap_or_else(|_| "127.0.0.1:3000".to_string());
    let listener = tokio::net::TcpListener::bind(&addr)
        .await
        .expect("Failed to bind server address");
    println!("Moneyku Rust server listening at http://{addr}");
    axum::serve(listener, app).await.unwrap();
}
