use Atlique;
select *from dim_rooms;

CREATE TABLE bookings (
    booking_id VARCHAR(50),
    property_id INT,
    booking_date DATE,
    check_in_date DATE,
    checkout_date DATE,
    no_guests INT,
    room_category VARCHAR(20),
    booking_platform VARCHAR(50),
    ratings_given FLOAT,
    booking_status VARCHAR(20),
    revenue_generated INT,
    revenue_realized INT
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/fact_bookings.csv'
INTO TABLE bookings
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS;
use Atlique;

select *from dim_date;
CREATE TABLE dim_date (
    `date` DATE,
    `mmm yy` VARCHAR(10),
    `week no` VARCHAR(10),
    `day_type` VARCHAR(10)
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/dim_date.csv'
INTO TABLE dim_date
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(`date`, `mmm yy`, `week no`, `day_type`);


select *from fact_aggregated_bookings;
CREATE TABLE fact_aggregated_bookings (
    property_id INT NOT NULL,
    check_in_date DATE NOT NULL,
    room_category VARCHAR(10) NOT NULL,
    successful_bookings INT NOT NULL,
    capacity INT NOT NULL
);
LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/fact_aggregated_bookings.csv'
INTO TABLE fact_aggregated_bookings
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(property_id, @check_in_date, room_category, successful_bookings, capacity)
SET check_in_date = STR_TO_DATE(@check_in_date, '%d-%b-%y');

-- 

/* ============================================================
   KPI 1: Total Revenue (Business Performance)
   Description: Shows total revenue realized from completed stays.
   Helps management understand overall business performance.
   ============================================================ */
SELECT 
    SUM(revenue_realized) AS total_revenue
FROM bookings
WHERE booking_status = 'Checked Out';


/* ============================================================
   KPI 2: Total Bookings (Demand Indicator)
   Description: Total number of bookings created in the system.
   Indicates customer demand and hotel popularity.
   ============================================================ */
SELECT 
    COUNT(*) AS total_bookings
FROM bookings;


/* ============================================================
   KPI 3: Occupancy Percentage (Capacity Utilization)
   Description: Measures how much of the available room capacity
   is actually utilized by customers.
   ============================================================ */
SELECT 
    ROUND((SUM(successful_bookings) * 100.0) / SUM(capacity), 2) AS occupancy_percentage
FROM fact_aggregated_bookings;


/* ============================================================
   KPI 4: Utilized Capacity (Rooms Sold)
   Description: Total number of rooms successfully booked.
   Helps evaluate hotel utilization efficiency.
   ============================================================ */
SELECT 
    SUM(successful_bookings) AS utilized_capacity
FROM fact_aggregated_bookings;


/* ============================================================
   KPI 5: Cancellation Rate (Customer Reliability)
   Description: Percentage of bookings that got cancelled.
   High cancellation rate indicates revenue leakage risk.
   ============================================================ */
SELECT 
    ROUND(
        (SUM(CASE WHEN booking_status = 'Cancelled' THEN 1 ELSE 0 END) * 100.0) / COUNT(*),
        2
    ) AS cancellation_rate_percentage
FROM bookings;


/* ============================================================
   KPI 6: Booking Status Split
   Description: Distribution of bookings into Checked Out,
   Cancelled and No Show categories.
   Helps identify customer behavior patterns.
   ============================================================ */
SELECT 
    booking_status,
    COUNT(*) AS booking_count
FROM bookings
GROUP BY booking_status;


/* ============================================================
   KPI 7: Weekday vs Weekend Revenue & Booking
   Description: Compares business performance on weekdays vs weekends.
   Useful for pricing strategy and demand planning.
   ============================================================ */
SELECT 
    d.day_type,
    COUNT(b.booking_id) AS total_bookings,
    SUM(b.revenue_realized) AS total_revenue
FROM bookings b
JOIN dim_date d 
    ON b.check_in_date = d.`date`
WHERE b.booking_status = 'Checked Out'
GROUP BY d.day_type;


/* ============================================================
   KPI 8: Monthly Revenue Trend
   Description: Tracks revenue growth or decline month by month.
   Helps identify seasonality trends.
   ============================================================ */
SELECT 
    DATE_FORMAT(check_in_date, '%Y-%m') AS month,
    SUM(revenue_realized) AS monthly_revenue
FROM bookings
WHERE booking_status = 'Checked Out'
GROUP BY month
ORDER BY month;


/* ============================================================
   KPI 9: Revenue by City & Hotel (Location Performance)
   Description: Identifies top performing cities and hotels.
   Helps management focus on high-performing properties.
   ============================================================ */
SELECT 
    h.city,
    h.property_name,
    SUM(b.revenue_realized) AS total_revenue
FROM bookings b
JOIN dim_hotels h 
    ON b.property_id = h.property_id
WHERE b.booking_status = 'Checked Out'
GROUP BY h.city, h.property_name
ORDER BY total_revenue DESC;


/* ============================================================
   KPI 10: Class-wise Revenue (Room Category Analysis)
   Description: Shows which room class generates highest revenue.
   Useful for pricing and inventory decisions.
   ============================================================ */
SELECT 
    b.room_category,
    SUM(b.revenue_realized) AS total_revenue
FROM bookings b
WHERE b.booking_status = 'Checked Out'
GROUP BY b.room_category
ORDER BY total_revenue DESC;


/* ============================================================
   KPI 11: Weekly Key Trends (Revenue, Booking, Occupancy)
   Description: Tracks weekly performance trends for revenue,
   bookings, and occupancy to identify growth/decline patterns.
   ============================================================ */
SELECT 
    YEAR(f.check_in_date) AS year,
    WEEK(f.check_in_date, 1) AS week_no,
    SUM(b.revenue_realized) AS weekly_revenue,
    COUNT(b.booking_id) AS total_bookings,
    ROUND((SUM(f.successful_bookings) * 100.0) / SUM(f.capacity), 2) AS weekly_occupancy_percentage
FROM fact_aggregated_bookings f
LEFT JOIN bookings b 
    ON f.property_id = b.property_id
   AND f.check_in_date = b.check_in_date
GROUP BY 
    YEAR(f.check_in_date), WEEK(f.check_in_date, 1)
ORDER BY 
    year, week_no;


/* ============================================================
   EXTRA INSIGHT 1: Average Revenue per Booking (Customer Value)
   Description: Shows how much revenue one booking generates on average.
   Helps in evaluating pricing strategy.
   ============================================================ */
SELECT 
    ROUND(SUM(revenue_realized) / COUNT(*), 2) AS avg_revenue_per_booking
FROM bookings
WHERE booking_status = 'Checked Out';


/* ============================================================
   EXTRA INSIGHT 2: Top 5 Hotels by Revenue (Top Performers)
   Description: Identifies best performing hotels based on revenue.
   Useful for best-practice replication.
   ============================================================ */
SELECT 
    h.property_name,
    h.city,
    SUM(b.revenue_realized) AS total_revenue
FROM bookings b
JOIN dim_hotels h 
    ON b.property_id = h.property_id
WHERE b.booking_status = 'Checked Out'
GROUP BY h.property_name, h.city
ORDER BY total_revenue DESC
LIMIT 5;


/* ============================================================
   EXTRA INSIGHT 3: Revenue by Booking Platform (Channel Performance)
   Description: Shows which booking platform brings maximum revenue.
   Helps in marketing budget allocation.
   ============================================================ */
SELECT 
    booking_platform,
    COUNT(*) AS total_bookings,
    SUM(revenue_realized) AS total_revenue
FROM bookings
WHERE booking_status = 'Checked Out'
GROUP BY booking_platform
ORDER BY total_revenue DESC;


/* ============================================================
   EXTRA INSIGHT 4: No-Show Rate (Operational Loss)
   Description: Identifies revenue loss due to customers not showing up.
   Helps in overbooking strategy planning.
   ============================================================ */
SELECT 
    ROUND(
        (SUM(CASE WHEN booking_status = 'No Show' THEN 1 ELSE 0 END) * 100.0) / COUNT(*),
        2
    ) AS no_show_rate_percentage
FROM bookings;


/* ============================================================
   EXTRA INSIGHT 5: City-wise Occupancy Rate (Market Penetration)
   Description: Shows how well hotels in each city utilize capacity.
   ============================================================ */
SELECT 
    h.city,
    ROUND((SUM(f.successful_bookings) * 100.0) / SUM(f.capacity), 2) AS city_occupancy_percentage
FROM fact_aggregated_bookings f
JOIN dim_hotels h 
    ON f.property_id = h.property_id
GROUP BY h.city
ORDER BY city_occupancy_percentage DESC;
