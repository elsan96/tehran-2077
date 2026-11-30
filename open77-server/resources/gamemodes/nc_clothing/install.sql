-- nc_clothing: همان جدولی که ریسورس هنگام استارت می‌سازد (MariaDB)
-- هر ردیف = یک لباس که یک نفر (subject از open77_transactions) دارد.
CREATE TABLE IF NOT EXISTS `nc_clothing_owned` (
    subject     VARCHAR(64)  NOT NULL,
    record      VARCHAR(160) NOT NULL,
    slot        VARCHAR(16)  NOT NULL,
    price       BIGINT       NOT NULL DEFAULT 0,
    state       VARCHAR(8)   NOT NULL DEFAULT 'pending',
    op_id       VARCHAR(96)  NOT NULL DEFAULT '',
    created_at  BIGINT       NOT NULL DEFAULT 0,
    PRIMARY KEY (subject, record),
    INDEX idx_op (op_id),
    INDEX idx_state (state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
