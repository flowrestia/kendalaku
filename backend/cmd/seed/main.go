package main

import (
	"flag"
	"log"
	"os"
	"path/filepath"

	"github.com/flowrestia/kendalaku/backend/internal/config"
	"github.com/flowrestia/kendalaku/backend/pkg/database"
)

func main() {
	reset := flag.Bool("reset", os.Getenv("SEED_RESET") == "true", "Reset data kendala demo dan hapus akun non-demo")
	flag.Parse()

	cfg := config.LoadConfig()

	log.Printf("[INFO] Menghubungkan ke MySQL di %s:%s (DB: %s)...", cfg.DBHost, cfg.DBPort, cfg.DBName)
	db, err := database.InitDB(cfg.DSN())
	if err != nil {
		log.Fatalf("[FATAL] Gagal menghubungkan ke database: %v", err)
	}
	defer db.Close()

	migrationsDir := filepath.Join(".", "migrations")
	if err := database.RunMigrations(cfg.MigrationDSN(), migrationsDir, cfg.DBName); err != nil {
		log.Fatalf("[FATAL] Migrasi database gagal: %v", err)
	}

	if err := database.SeedDatabaseWithOptions(db, *reset); err != nil {
		log.Fatalf("[FATAL] Seeding database gagal: %v", err)
	}

	log.Println("[INFO] Proses cmd/seed selesai.")
}
