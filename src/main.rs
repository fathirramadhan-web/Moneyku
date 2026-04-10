mod finance;
mod models;
mod store;

use axum::{routing::get, Json, Router};
use serde_json::{json, Value};
use std::path::PathBuf;

#[tokio::main]
async fn main() {
    let state = store::AppState::load_or_seed(PathBuf::from("data/moneyku.json"));
    let app = Router::new()
        .route("/api/health", get(health))
        .with_state(state);

    let listener = tokio::net::TcpListener::bind("127.0.0.1:3000")
        .await
        .expect("Failed to bind 127.0.0.1:3000");
    println!("Moneyku Rust server listening at http://127.0.0.1:3000");
    axum::serve(listener, app).await.unwrap();
}

async fn health() -> Json<Value> {
    Json(json!({ "ok": true, "app": "Moneyku" }))
}
