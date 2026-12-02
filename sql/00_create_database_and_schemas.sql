-- =========================================================================
-- MavenTech Sales Pipeline Analytics: SQL
-- =========================================================================
-- Author : Sahil Bhowad
-- Tool : SQL Server (SSMS)
-- Script : 00_create_database_and_schemas.sql
-- Purpose :
--	1. Create the database maventech_crm.
--	2. Create the four schemas (folders) used in the project:
--	   stg   = raw copy of the CSV files (never modified)
--	   clean = cleaned tables
--	   dw    = star schema (1 fact table + 4 dimension tables)
--	   rpt   = reporting views and stored procedures
-- =========================================================================

-- Create Database
IF DB_ID('maventech_crm') IS NULL
	CREATE DATABASE maventech_crm ;
GO

USE maventech_crm ;
GO

-- Creating schema (CREATE SCHEMA must be the only statement in its batch, so it is wrapped in EXEC.)
IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg') ;
GO
IF SCHEMA_ID('clean') IS NULL EXEC('CREATE SCHEMA clean') ;
GO
IF SCHEMA_ID('dw') IS NULL EXEC('CREATE SCHEMA dw') ;
GO
IF SCHEMA_ID('rpt') IS NULL EXEC('CREATE SCHEMA rpt') ;
GO

-- Verify existence of schema names from the database.
SELECT name AS schema_name
FROM sys.schemas
WHERE name IN ('stg', 'clean', 'dw', 'rpt')
ORDER BY name
;