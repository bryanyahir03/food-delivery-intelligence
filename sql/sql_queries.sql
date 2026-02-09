USE DeliveryDB;
GO


-- Top 5 customer areas with highest average delivery time in the last 30 days.
SELECT TOP 5
	customer_area,
	AVG(delivery_time_min) average_delivery_time_min
FROM 
	[DeliveryDB].[dbo].[deliveries]
WHERE order_placed_at >= CAST(DATEADD(DAY, -30, GETDATE()) AS DATE)
GROUP BY customer_area
ORDER BY AVG(delivery_time_min) DESC


-- Average delivery time per traffic condition, by restaurant area and cuisine type.
SELECT 
	d.traffic_condition,
	d.restaurant_area,
	r.cuisine_type,
	AVG(delivery_time_min) average_delivery_time_min
FROM 
	[DeliveryDB].[dbo].[deliveries] d
	LEFT JOIN [DeliveryDB].[dbo].[orders] o
		ON (d.delivery_id = o.delivery_id)
	LEFT JOIN [DeliveryDB].[dbo].[restaurants] r
		ON (o.restaurant_id = r.restaurant_id)
GROUP BY d.traffic_condition, d.restaurant_area, r.cuisine_type


-- Top 10 delivery people with the fastest average delivery time, considering only those with at least 50 deliveries and who are still active.
SELECT TOP 10
	dp.delivery_person_id,
	dp.[name],
	dp.region,
	dp.hired_date,
	dp.is_active,
	COUNT(d.delivery_id) total_deliveries,
	AVG(d.delivery_time_min) average_delivery_time_min
FROM 
	[DeliveryDB].[dbo].[deliveries] d
	LEFT JOIN [DeliveryDB].[dbo].[delivery_persons] dp
		ON (d.delivery_person_id = dp.delivery_person_id)
WHERE 
	dp.is_active = 1
GROUP BY
	dp.delivery_person_id,
	dp.[name],
	dp.region,
	dp.hired_date,
	dp.is_active
HAVING COUNT(d.delivery_id) >= 50
ORDER BY AVG(d.delivery_time_min) DESC
	

-- The most profitable restaurant area in the last 3 months, defined as the area with the highest total order value.
SELECT TOP 1
	r.area,
	SUM(o.order_value) [total_order_value]
FROM 
	[DeliveryDB].[dbo].[orders] o
	LEFT JOIN [DeliveryDB].[dbo].[restaurants] r
		ON (o.restaurant_id = r.restaurant_id)
	LEFT JOIN [DeliveryDB].[dbo].[deliveries] d
		ON (o.delivery_id = d.delivery_id)
WHERE
	order_placed_at >= CAST(DATEADD(MONTH, -3, GETDATE()) AS DATE)
GROUP BY
	r.area
ORDER BY SUM(o.order_value) DESC



-- Identify whether any delivery people show an increasing trend in average delivery time.

-- For this analysis the close-form of least sqaures regression formula is used. 
-- Ref. https://en.wikipedia.org/wiki/Simple_linear_regression
WITH deliveries_time_series as (
	SELECT
		dp.delivery_person_id,
		dp.[name],
		dp.region,
		dp.hired_date,
		dp.is_active,
		DATEPART(YEAR, d.order_placed_at) [Year],
		DATEPART(ISO_WEEK, d.order_placed_at) [Week],
		COUNT(d.delivery_id) total_deliveries,
		AVG(d.delivery_time_min) average_delivery_time_min
	FROM 
		[DeliveryDB].[dbo].[deliveries] d
		LEFT JOIN [DeliveryDB].[dbo].[delivery_persons] dp
			ON (d.delivery_person_id = dp.delivery_person_id)
	WHERE 
		dp.is_active = 1
		AND d.order_placed_at >= CAST(DATEADD(WEEK, -4, order_placed_at) AS DATE) -- Only last 4 weeks
	GROUP BY
		dp.delivery_person_id,
		dp.[name],
		dp.region,
		dp.hired_date,
		dp.is_active,
		DATEPART(YEAR, d.order_placed_at),
		DATEPART(ISO_WEEK, d.order_placed_at)
)
, SequencedData AS (
    SELECT 
        *,
        DENSE_RANK() OVER (ORDER BY [Year], [Week]) AS x, -- Our 'x' variable
        CAST(total_deliveries AS FLOAT) AS y            -- Our 'y' variable
    FROM deliveries_time_series
)
SELECT 
    delivery_person_id,
	[name],
	region,
	hired_date,
	is_active,
    [name],
    (COUNT(*) * SUM(x * y) - SUM(x) * SUM(y)) / 
    NULLIF((COUNT(*) * SUM(POWER(x, 2)) - POWER(SUM(x), 2)), 0) AS delivery_trend_slope
FROM 
    SequencedData
GROUP BY 
    delivery_person_id,
	[name],
	region,
	hired_date,
	is_active
HAVING ((COUNT(*) * SUM(x * y) - SUM(x) * SUM(y)) / 
    NULLIF((COUNT(*) * SUM(POWER(x, 2)) - POWER(SUM(x), 2)), 0)) > 0