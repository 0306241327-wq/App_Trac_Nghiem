-- Tạo cơ sở dữ liệu
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'online_exam_db')
BEGIN
    CREATE DATABASE online_exam_db;
END
GO

USE online_exam_db;
GO

-- 1. Bảng USERS (Người dùng)
CREATE TABLE users (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name NVARCHAR(150) NOT NULL,
    avatar_url VARCHAR(500) NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'USER',     -- VD: 'ADMIN', 'USER'
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE', -- VD: 'ACTIVE', 'BANNED', 'INACTIVE'
    is_deleted BIT NOT NULL DEFAULT 0,
    created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);
GO

-- 2. Bảng REFRESH_TOKENS (Quản lý phiên đăng nhập)
CREATE TABLE refresh_tokens (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    user_id BIGINT NOT NULL,
    token_hash VARCHAR(255) NOT NULL,
    expires_at DATETIME2 NOT NULL,
    revoked BIT NOT NULL DEFAULT 0,
    CONSTRAINT fk_refresh_tokens_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
GO

-- 3. Bảng TOPICS (Chủ đề / Danh mục đề thi)
CREATE TABLE topics (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(200) NOT NULL UNIQUE,
    description NVARCHAR(MAX) NULL,
    display_order INT NOT NULL DEFAULT 0,
    is_deleted BIT NOT NULL DEFAULT 0
);
GO

-- 4. Bảng EXAMS (Bộ đề thi)
CREATE TABLE exams (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    topic_id BIGINT NOT NULL,
    created_by BIGINT NOT NULL,
    title NVARCHAR(255) NOT NULL,
    description NVARCHAR(MAX) NULL,
    total_score DECIMAL(10, 2) NOT NULL DEFAULT 10.00,
    duration_minutes INT NULL, -- NULL nếu không giới hạn thời gian
    max_attempts INT NULL,     -- NULL nếu không giới hạn số lần làm
    shuffle_questions BIT NOT NULL DEFAULT 0,
    shuffle_answers BIT NOT NULL DEFAULT 0,
    show_answer_after_submit BIT NOT NULL DEFAULT 1,
    status VARCHAR(50) NOT NULL DEFAULT 'DRAFT', -- VD: 'DRAFT', 'PUBLISHED', 'ARCHIVED'
    is_deleted BIT NOT NULL DEFAULT 0,
    CONSTRAINT fk_exams_topic FOREIGN KEY (topic_id) REFERENCES topics(id),
    CONSTRAINT fk_exams_creator FOREIGN KEY (created_by) REFERENCES users(id)
);
GO

-- 5. Bảng QUESTIONS (Câu hỏi trong đề)
CREATE TABLE questions (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    exam_id BIGINT NOT NULL,
    content NVARCHAR(MAX) NOT NULL,
    image_url VARCHAR(500) NULL,
    explanation NVARCHAR(MAX) NULL,
    type VARCHAR(50) NOT NULL DEFAULT 'SINGLE_CHOICE', -- VD: 'SINGLE_CHOICE', 'MULTIPLE_CHOICE'
    points DECIMAL(10, 2) NOT NULL DEFAULT 1.00,
    order_index INT NOT NULL DEFAULT 0,
    is_deleted BIT NOT NULL DEFAULT 0,
    CONSTRAINT fk_questions_exam FOREIGN KEY (exam_id) REFERENCES exams(id) ON DELETE CASCADE
);
GO

-- 6. Bảng ANSWER_OPTIONS (Các đáp án lựa chọn)
CREATE TABLE answer_options (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    question_id BIGINT NOT NULL,
    content NVARCHAR(MAX) NOT NULL,
    is_correct BIT NOT NULL DEFAULT 0,
    order_index INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_answer_options_question FOREIGN KEY (question_id) REFERENCES questions(id) ON DELETE CASCADE
);
GO

-- 7. Bảng ATTEMPTS (Lượt làm bài thi của người dùng)
CREATE TABLE attempts (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    user_id BIGINT NOT NULL,
    exam_id BIGINT NOT NULL,
    attempt_no INT NOT NULL DEFAULT 1,
    started_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    deadline_at DATETIME2 NULL,
    submitted_at DATETIME2 NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'IN_PROGRESS', -- VD: 'IN_PROGRESS', 'SUBMITTED', 'EXPIRED'
    correct_count INT NOT NULL DEFAULT 0,
    total_questions INT NOT NULL DEFAULT 0,
    score DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    duration_seconds INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_attempts_user FOREIGN KEY (user_id) REFERENCES users(id),
    CONSTRAINT fk_attempts_exam FOREIGN KEY (exam_id) REFERENCES exams(id)
);
GO

-- 8. Bảng ATTEMPT_QUESTIONS (Chi tiết từng câu hỏi trong lượt thi)
CREATE TABLE attempt_questions (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    attempt_id BIGINT NOT NULL,
    question_id BIGINT NOT NULL,
    display_order INT NOT NULL DEFAULT 0,
    option_order VARCHAR(100) NULL, -- Lưu thứ tự xáo trộn đáp án, VD: "3,1,4,2"
    is_correct BIT NOT NULL DEFAULT 0,
    earned_points DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    CONSTRAINT fk_attempt_questions_attempt FOREIGN KEY (attempt_id) REFERENCES attempts(id) ON DELETE CASCADE,
    CONSTRAINT fk_attempt_questions_question FOREIGN KEY (question_id) REFERENCES questions(id)
);
GO

-- 9. Bảng ATTEMPT_SELECTIONS (Đáp án người dùng đã chọn)
CREATE TABLE attempt_selections (
    attempt_question_id BIGINT NOT NULL,
    option_id BIGINT NOT NULL,
    PRIMARY KEY (attempt_question_id, option_id),
    CONSTRAINT fk_selections_attempt_question FOREIGN KEY (attempt_question_id) REFERENCES attempt_questions(id) ON DELETE CASCADE,
    CONSTRAINT fk_selections_option FOREIGN KEY (option_id) REFERENCES answer_options(id)
);
GO

-- Tạo thêm các Non-Clustered Index để tối ưu truy vấn
CREATE INDEX idx_exams_topic_id ON exams(topic_id);
CREATE INDEX idx_questions_exam_id ON questions(exam_id);
CREATE INDEX idx_attempts_user_exam ON attempts(user_id, exam_id);
CREATE INDEX idx_attempts_leaderboard ON attempts(exam_id, score DESC, duration_seconds ASC);
GO