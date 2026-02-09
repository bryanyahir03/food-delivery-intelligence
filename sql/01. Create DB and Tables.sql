/*
@sql_version:
	Microsoft SQL Server 2025 (RTM) - 17.0.1000.7 (X64) Express Edition (64-bit)

@author: bhernandez
@description: 
	This script creates the database in a SQL Server instance, 
	it also creates the tables needed for the analysisis. 
*/

USE master;
GO

-- 1. Create database if not exist
IF DB_ID('DeliveryDB') IS NULL
BEGIN
	CREATE DATABASE [DeliveryDB];
END
GO


USE DeliveryDB;
GO

-- 2. Create Delivery-level table
IF OBJECT_ID('dbo.deliveries', 'U') IS NOT NULL DROP TABLE dbo.deliveries;
CREATE TABLE dbo.deliveries (
	delivery_id VARCHAR(100) PRIMARY KEY,
	delivery_person_id VARCHAR(100),
	restaurant_area VARCHAR(100),
	customer_area VARCHAR(100),
	delivery_distance_km DECIMAL(8, 2),
	delivery_time_min INT,
	order_placed_at DATETIME2(0),
	weather_condition VARCHAR(100),
	traffic_condition VARCHAR(100),
	delivery_rating DECIMAL(3, 2)
)


-- 3. Create Delivery Personnel table
-- Fix: delivery_person_id was type INT, but VARCHAR in deliveries. 
-- Standarizing type to VARCHAR
IF OBJECT_ID('dbo.delivery_persons', 'U') IS NOT NULL DROP TABLE dbo.delivery_persons;
CREATE TABLE dbo.delivery_persons (
	delivery_person_id VARCHAR(100) PRIMARY KEY,
	[name] VARCHAR(255),
	region VARCHAR(100),
	hired_date DATE,
	is_active BIT
)

-- 4. Create Restaurants table
IF OBJECT_ID('dbo.restaurants', 'U') IS NOT NULL DROP TABLE dbo.restaurants;
CREATE TABLE dbo.restaurants (
	restaurant_id VARCHAR(100) PRIMARY KEY,
	area VARCHAR(100),
	[name] VARCHAR(255),
	cuisine_type VARCHAR(100),
	avg_prepation_time_min DECIMAL(6, 2)
)

-- 5. Create Orders table
-- Note: Why is the primary id of type INT when others are VARCHAR?
IF OBJECT_ID('dbo.orders', 'U') IS NOT NULL DROP TABLE dbo.orders;
CREATE TABLE dbo.orders (
	order_id INT PRIMARY KEY,
	delivery_id VARCHAR(100),
	restaurant_id VARCHAR(100),
	customer_id VARCHAR(100),
	order_value DECIMAL(10, 2),
	items_count INT
)

-- 6. Create customers table
-- Note: Hypothetical table needed to analyze orders (customer_id)
IF OBJECT_ID('dbo.customers', 'U') IS NOT NULL DROP TABLE dbo.customers;
CREATE TABLE dbo.customers (
	customer_id VARCHAR(100) PRIMARY KEY,
	first_name VARCHAR(100),
	last_name VARCHAR(100),
	email VARCHAR(255),
	phone_number VARCHAR(50),
	preferred_area VARCHAR(100),
	signup_date DATE DEFAULT GETDATE(),
	is_premium_member BIT DEFAULT 0
)

-- 7. Adding relations between tables
-- deliveries -> delivery_persons
ALTER TABLE dbo.deliveries
ADD CONSTRAINT FK_deliveries_delivery_persons
FOREIGN KEY (delivery_person_id) REFERENCES dbo.delivery_persons (delivery_person_id);
GO

-- orders -> deliveries
ALTER TABLE dbo.orders
ADD CONSTRAINT FK_orders_deliveries FOREIGN KEY (delivery_id) REFERENCES dbo.deliveries (delivery_id);
GO

-- ordes -> restaurants
ALTER TABLE dbo.orders
ADD CONSTRAINT FK_orders_restaurants
FOREIGN KEY (restaurant_id) REFERENCES dbo.restaurants (restaurant_id);
GO

-- orders -> customers
ALTER TABLE dbo.orders
ADD CONSTRAINT FK_orders_customers
FOREIGN KEY (customer_id)
REFERENCES dbo.customers (customer_id);
GO