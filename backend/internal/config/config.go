package config

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"

	"github.com/joho/godotenv"
)

const defaultDevJWTSecret = "kendalaku_jwt_super_secret_key_2026"

type Config struct {
	AppEnv         string
	GinMode        string
	AppPort        string
	DBHost         string
	DBPort         string
	DBUser         string
	DBPassword     string
	DBName         string
	JWTSecret      string
	JWTExpiryHours int
	CORSOrigins    string
}

func LoadConfig() *Config {
	// Memuat .env jika tersedia (tidak error jika tidak ada, misalnya di Docker)
	_ = godotenv.Load()

	expiryHours, err := strconv.Atoi(getEnv("JWT_EXPIRY_HOURS", "72"))
	if err != nil {
		expiryHours = 72
	}

	cfg := &Config{
		AppEnv:         getEnv("APP_ENV", "development"),
		GinMode:        getEnv("GIN_MODE", ""),
		AppPort:        getEnv("APP_PORT", "8080"),
		DBHost:         getEnv("DB_HOST", "127.0.0.1"),
		DBPort:         getEnv("DB_PORT", "3307"),
		DBUser:         getEnv("DB_USER", "kendalaku_user"),
		DBPassword:     getEnv("DB_PASSWORD", "kendalaku_pass"),
		DBName:         getEnv("DB_NAME", "kendalaku_db"),
		JWTSecret:      getEnv("JWT_SECRET", ""),
		JWTExpiryHours: expiryHours,
		CORSOrigins:    getEnv("CORS_ORIGINS", ""),
	}

	if strings.EqualFold(cfg.AppEnv, "production") {
		if cfg.JWTSecret == "" || cfg.JWTSecret == defaultDevJWTSecret {
			log.Fatal("[FATAL] JWT_SECRET wajib disetel dan tidak boleh menggunakan nilai default pada mode production")
		}
	} else if cfg.JWTSecret == "" {
		log.Println("[WARN] JWT_SECRET kosong, menggunakan fallback rahasia default (khusus development)")
		cfg.JWTSecret = defaultDevJWTSecret
	}

	return cfg
}

func (c *Config) DSN() string {
	// parseTime=true dan loc=UTC wajib sesuai aturan spesifikasi UTC MySQL
	return fmt.Sprintf("%s:%s@tcp(%s:%s)/%s?charset=utf8mb4&parseTime=true&loc=UTC",
		c.DBUser, c.DBPassword, c.DBHost, c.DBPort, c.DBName)
}

func (c *Config) MigrationDSN() string {
	// Khusus migrasi golang-migrate: tambahkan multiStatements=true agar dapat mengeksekusi multiple DDL statements
	return fmt.Sprintf("%s:%s@tcp(%s:%s)/%s?charset=utf8mb4&parseTime=true&loc=UTC&multiStatements=true",
		c.DBUser, c.DBPassword, c.DBHost, c.DBPort, c.DBName)
}

func getEnv(key, defaultVal string) string {
	if val, ok := os.LookupEnv(key); ok {
		return val
	}
	return defaultVal
}
