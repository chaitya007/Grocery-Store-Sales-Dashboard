-- DATA CLEANING

SELECT *
FROM grocery;

CREATE TABLE grocery_1
LIKE grocery;

INSERT grocery_1
SELECT *
FROM grocery;

SELECT *
FROM grocery_1;

ALTER TABLE grocery_1
RENAME COLUMN `Item Fat Content` TO item_fat_content;
ALTER TABLE grocery_1
RENAME COLUMN `Item Identifier` TO item_identifier;
ALTER TABLE grocery_1
RENAME COLUMN `Item Type` TO item_type;
ALTER TABLE grocery_1
RENAME COLUMN `Outlet Establishment Year` TO est_year;
ALTER TABLE grocery_1
RENAME COLUMN `Outlet Identifier` TO outlet_identifier;
ALTER TABLE grocery_1
RENAME COLUMN `Outlet Location Type` TO outlet_loc_type;
ALTER TABLE grocery_1
RENAME COLUMN `Outlet Size` TO outlet_size;
ALTER TABLE grocery_1
RENAME COLUMN `Outlet Type` TO outlet_type;
ALTER TABLE grocery_1
RENAME COLUMN `Item Visibility` TO item_visibility;
ALTER TABLE grocery_1
RENAME COLUMN `Item Weight` TO item_weight;

SELECT DISTINCT item_fat_content
FROM grocery_1;

UPDATE grocery_1
SET item_fat_content = 'Low Fat'
WHERE item_fat_content = 'LF' OR item_fat_content = 'low fat';
UPDATE grocery_1
SET item_fat_content = 'Regular'
WHERE item_fat_content = 'reg';

-- EDA

-- KPI
SELECT CAST(SUM(Sales) AS DECIMAL(10,2)) as Total_Sales
FROM grocery_1;
SELECT CAST(AVG(Sales) AS DECIMAL(10,2)) as AVG_Sales
FROM grocery_1;
SELECT COUNT(*) as Total_Items
FROM grocery_1;
SELECT CAST(AVG(Rating) AS DECIMAL (10,2)) as AVG_Rating
FROM grocery_1;

-- Interval Time
SELECT MIN(est_year) , MAX(est_year)
FROM grocery_1;

-- Product category with highest total sales
SELECT item_type , CAST(SUM(Sales) AS DECIMAL(10,2)) as Sales
FROM grocery_1
GROUP BY item_type
ORDER BY 2 DESC;

-- Product category with highest average sales
SELECT item_type , CAST(AVG(Sales) AS DECIMAL(10,2)) as AVG_Sales
FROM grocery_1
GROUP BY item_type
ORDER BY 2 DESC;

-- Which products have high ratings but low sales?
SELECT *
FROM grocery_1
ORDER BY RATING DESC, Sales;

-- Which product categories have high visibility but low sales?
SELECT AVG(item_visibility)
FROM grocery_1;
SELECT item_type , AVG(item_visibility) as item_visibility , AVG(Sales) as Sales
FROM grocery_1
GROUP BY item_type
HAVING item_visibility > (
       SELECT AVG(item_visibility)
       FROM grocery_1
) AND
 Sales < (
      SELECT AVG(Sales)
      FROM grocery_1
)
ORDER BY 2 DESC;

-- Which products have sales above average but visibility below average?
SELECT item_identifier, item_type, item_visibility, Sales
FROM grocery_1
WHERE Sales > (SELECT AVG(Sales) FROM grocery_1)
 AND item_visibility < (SELECT AVG(item_visibility) FROM grocery_1);

-- What percentage of total sales comes from each product category?
SELECT item_type , SUM(Sales) as Sales , ROUND( SUM(Sales) * 100.0 / (SELECT SUM(Sales) FROM grocery_1) , 1) as sales_percentage
FROM grocery_1
GROUP BY item_type
ORDER BY 3 DESC;

-- What is the total sales by fat content?
SELECT item_fat_content , SUM(Sales) as Sales
FROM grocery_1
GROUP BY item_fat_content;

-- Does fat content have an impact on average sales?
SELECT item_fat_content, AVG(Sales) AS avg_sales
FROM grocery_1
GROUP BY item_fat_content
ORDER BY avg_sales DESC;

-- Which outlet type has the highest average sales per product?
SELECT outlet_type , AVG(Sales) as Sales
FROM grocery_1
GROUP BY outlet_type
ORDER BY 2 DESC;

-- Which outlet size has the highest average sales?
SELECT outlet_size, AVG(Sales) as Sales
FROM grocery_1
GROUP BY outlet_size
ORDER BY 2 DESC;

-- Which location tier generates the highest average sales?
SELECT outlet_loc_type, AVG(Sales) as Sales
FROM grocery_1
GROUP BY outlet_loc_type
ORDER BY 2 DESC;

-- Which outlet type performs best in each location tier?
WITH perf AS
(
SELECT outlet_loc_type, outlet_type , AVG(Sales) as Sales,
       DENSE_RANK() OVER(PARTITION BY outlet_loc_type ORDER BY AVG(Sales) DESC) as ranking
FROM grocery_1
GROUP BY outlet_loc_type , outlet_type
)
SELECT outlet_loc_type, outlet_type , Sales, ranking
FROM perf
WHERE ranking =1;

-- How many outlets were established in each year?
SELECT est_year , COUNT(DISTINCT outlet_identifier) as total_outlets
FROM grocery_1
GROUP BY est_year;

-- Do newer outlets generate more sales than older outlets?
SELECT
       CASE 
            WHEN est_year > 2015 THEN 'New'
            ELSE 'Old'
	   END AS outlet_age_grp,
       AVG(Sales) as avg_sales,
       SUM(Sales) as total_sales
FROM grocery_1
GROUP BY outlet_age_grp;

-- Which product categories perform best in newer outlets?
WITH perf AS
(
 SELECT est_year , item_type , DENSE_RANK() OVER(PARTITION BY est_year ORDER BY AVG(Sales) DESC) as ranking
 FROM grocery_1
 WHERE est_year >= 2015
 GROUP BY est_year , item_type
)
 SELECT *
 FROM perf
 WHERE ranking =1;
 
 -- Which highly rated product categories have below-average sales?
 WITH ranked_products AS (
    SELECT
        Rating,
        ROW_NUMBER() OVER (ORDER BY Rating DESC) AS rn,
        COUNT(*) OVER () AS total_products
    FROM grocery_1
),
top_20 AS (
    SELECT Rating
    FROM ranked_products
    WHERE rn <= CEIL(total_products * 0.20)
)
SELECT AVG(Rating) AS high_rating
FROM top_20;

 -- Do highly rated products generate higher sales?
 SELECT 
       CASE 
           WHEN Rating >= 4.56 THEN 'High Rating'
           ELSE 'Low Rating'
		END AS rating_grp,
        AVG(Sales) as avg_sales,
        SUM(Sales) as total_sales
FROM grocery_1
GROUP BY rating_grp;

-- Highly rated products with below-average sales.
SELECT item_type , AVG(Sales) as avg_sales
FROM grocery_1
WHERE Rating >= 4.56
GROUP BY item_type
HAVING avg_sales < (SELECT AVG(Sales) FROM grocery_1)
ORDER BY 2 ;
SELECT item_type , AVG(item_visibility) as i_v ,AVG(Sales) as avg_sales
FROM grocery_1
WHERE Rating >= 4.56
GROUP BY item_type
HAVING avg_sales < (SELECT AVG(Sales) FROM grocery_1) AND i_v < (SELECT AVG(item_visibility) FROM grocery_1)
ORDER BY 2 ;

-- Which product categories generate high sales but have low average ratings?
SELECT item_type , AVG(Sales) as avg_sale , AVG(Rating) avg_rating
FROM grocery_1
GROUP BY item_type
HAVING avg_sale > ( SELECT AVG(Sales) FROM grocery_1)
     AND avg_rating < (SELECT AVG(Rating) FROM grocery_1)
ORDER BY 2 DESC, 1;

-- Which outlet type has the highest sales efficiency?
SELECT outlet_identifier , (AVG(Sales) /   AVG(item_visibility) ) as efficiency
FROM grocery_1
GROUP BY outlet_identifier
ORDER BY 2 DESC;

-- Top 3 products in each category
WITH rnk AS
(
 SELECT item_type , item_identifier , DENSE_RANK() OVER(PARTITION BY item_type ORDER BY AVG(Sales) DESC) as ranking
 FROM grocery_1
 GROUP BY item_type , item_identifier
)
SELECT *
FROM rnk
WHERE ranking <=3 ;

-- All metric by Outlet Type
SELECT outlet_type, 
        CAST(SUM(Sales) AS DECIMAL(10,2)) AS Total_Sales,
		CAST(AVG(Sales) AS DECIMAL(10,0)) AS Avg_Sales,
		COUNT(*) AS No_Of_Items,
		CAST(AVG(Rating) AS DECIMAL(10,2)) AS Avg_Rating,
		CAST(AVG(item_visibility) AS DECIMAL(10,2)) AS Item_Visibility
FROM grocery_1
GROUP BY outlet_type
ORDER BY 2 DESC;
