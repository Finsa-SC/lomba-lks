-- 1. Buat database learn_user jika belum ada
IF DB_ID(N'learn_user') IS NULL
BEGIN
    CREATE DATABASE [learn_user];
END
GO

USE [learn_user];
GO

-- 2. Buat tabel Users jika belum ada
IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Users (
        Id INT IDENTITY(1,1) NOT NULL,
        Username NVARCHAR(50) NOT NULL,
        DisplayName NVARCHAR(100) NOT NULL,
        Email NVARCHAR(150) NOT NULL,
        PasswordHash NVARCHAR(255) NOT NULL,
        Role NVARCHAR(20) NOT NULL CONSTRAINT DF_Users_Role DEFAULT N'user',
        IsActive BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT 1,
        CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2(0) NULL,
        CONSTRAINT PK_Users PRIMARY KEY CLUSTERED (Id ASC),
        CONSTRAINT UQ_Users_Username UNIQUE (Username),
        CONSTRAINT UQ_Users_Email UNIQUE (Email),
        CONSTRAINT CK_Users_Role CHECK (Role IN (N'admin', N'moderator', N'user'))
    );
END
GO

-- 3. Seed 10 karakter
WITH SeedUsers (Username, DisplayName, Email, PasswordHash, Role, IsActive, CreatedAt) AS (
    SELECT N'upin', N'Upin', N'upin@kampungdurianruntuh.my', N'hash_upin_123', N'admin', 1, N'2026-12-01T08:00:00' UNION ALL
    SELECT N'ipin', N'Ipin', N'ipin@kampungdurianruntuh.my', N'hash_ipin_123', N'user', 1, N'2026-12-01T08:05:00' UNION ALL
    SELECT N'kakros', N'Kak Ros', N'kakros@kampungdurianruntuh.my', N'hash_kakros_123', N'moderator', 1, N'2026-12-01T08:10:00' UNION ALL
    SELECT N'opah', N'Opah', N'opah@kampungdurianruntuh.my', N'hash_opah_123', N'admin', 1, N'2026-12-01T08:15:00' UNION ALL
    SELECT N'mail', N'Ismail (Mail)', N'mail@kampungdurianruntuh.my', N'hash_mail_123', N'user', 1, N'2026-12-01T08:20:00' UNION ALL
    SELECT N'mei_mei', N'Mei Mei', N'meimei@kampungdurianruntuh.my', N'hash_meimei_123', N'user', 1, N'2026-12-01T08:25:00' UNION ALL
    SELECT N'ehsan', N'Ehsan', N'ehsan@kampungdurianruntuh.my', N'hash_ehsan_123', N'user', 1, N'2026-12-01T08:30:00' UNION ALL
    SELECT N'fizi', N'Fizi', N'fizi@kampungdurianruntuh.my', N'hash_fizi_123', N'user', 1, N'2026-12-01T08:35:00' UNION ALL
    SELECT N'jarjit', N'Jarjit Singh', N'jarjit@kampungdurianruntuh.my', N'hash_jarjit_123', N'user', 1, N'2026-12-01T08:40:00' UNION ALL
    SELECT N'susanti', N'Susanti', N'susanti@kampungdurianruntuh.my', N'hash_susanti_123', N'user', 0, N'2026-12-01T08:45:00'
)
INSERT INTO dbo.Users (Username, DisplayName, Email, PasswordHash, Role, IsActive, CreatedAt)
SELECT
    s.Username,
    s.DisplayName,
    s.Email,
    s.PasswordHash,
    s.Role,
    s.IsActive,
    s.CreatedAt
FROM SeedUsers AS s
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Users AS u
    WHERE u.Username = s.Username
       OR u.Email = s.Email
);
GO

-- Cek hasil akhir
SELECT * FROM dbo.Users;
GO
