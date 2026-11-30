-- nc_orgs: همان جدول‌هایی که ریسورس هنگام استارت می‌سازد (MariaDB)
CREATE TABLE IF NOT EXISTS `nc_orgs` (
    id          VARCHAR(32)  NOT NULL PRIMARY KEY,
    kind        VARCHAR(16)  NOT NULL,
    label       VARCHAR(160) NOT NULL,
    owner       VARCHAR(64)  NULL,
    base_x      DOUBLE NULL,
    base_y      DOUBLE NULL,
    base_z      DOUBLE NULL,
    base_yaw    DOUBLE NULL,
    created_at  BIGINT NOT NULL DEFAULT 0,
    INDEX idx_kind (kind)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `nc_org_members` (
    identifier  VARCHAR(64)  NOT NULL,
    kind        VARCHAR(16)  NOT NULL,
    org_id      VARCHAR(32)  NOT NULL,
    `rank`      TINYINT      NOT NULL DEFAULT 0,
    name        VARCHAR(80)  NOT NULL DEFAULT '',
    joined_at   BIGINT       NOT NULL DEFAULT 0,
    hired_by    VARCHAR(80)  NOT NULL DEFAULT '',
    PRIMARY KEY (identifier, kind),
    INDEX idx_org (org_id, `rank`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
