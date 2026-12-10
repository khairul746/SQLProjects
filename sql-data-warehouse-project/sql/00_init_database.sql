/* =============================================================================
   00_init_database.sql
   Purpose : Create the data warehouse database and its three schemas
             (bronze, silver, gold) that implement the Medallion Architecture.
   Engine  : PostgreSQL 13+

   WARNING:
   This script drops and recreates the 'data_warehouse' database. Make sure
   you have no important data in it before running this.

   Note: run the DROP/CREATE DATABASE lines from a different database
   (e.g. `psql -d postgres -f sql/00_init_database.sql`), since PostgreSQL
   will not let you drop a database you're currently connected to.
   ============================================================================= */

-- Drop and recreate the 'data_warehouse' database
DROP DATABASE IF EXISTS data_warehouse;
CREATE DATABASE data_warehouse;

-- Everything below runs inside data_warehouse (reconnect with \c in psql,
-- or point your next command at -d data_warehouse)
\c data_warehouse

-- Create the three Medallion Architecture schemas
CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;
