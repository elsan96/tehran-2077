-- nc_core: همان جدولی که ریسورس خودش هنگام استارت می‌سازد (MariaDB)
CREATE TABLE IF NOT EXISTS `nc_logs` (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resource    VARCHAR(64) NOT NULL,
    kind        VARCHAR(64) NOT NULL,
    actor       VARCHAR(80) NULL,
    actor_name  VARCHAR(80) NULL,
    amount      BIGINT NULL,
    data        TEXT NULL,
    INDEX idx_kind_time (kind, created_at),
    INDEX idx_actor_time (actor, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
