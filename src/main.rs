mod finance;
mod models;
mod routes;
mod store;

use axum::Router;
use std::path::PathBuf;
use tower_http::{
    cors::CorsLayer,
    services::{ServeDir, ServeFile},
};

#[tokio::main]
async fn main() {
    let state = store::AppState::load_or_seed(PathBuf::from("data/moneyku.json"));

    let spa = ServeDir::new("static").not_found_service(ServeFile::new("static/index.html"));

    let app = Router::new()
        .nest("/api", routes::api_router())
        .fallback_service(spa)
        .layer(CorsLayer::permissive())
        .with_state(state);

    let addr = "127.0.0.1:3000";
    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("Failed to bind 127.0.0.1:3000");
    println!("Moneyku Rust server listening at http://{addr}");
    axum::serve(listener, app).await.unwrap();
}
