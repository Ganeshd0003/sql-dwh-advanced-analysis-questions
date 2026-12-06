USE DataWarehouse;
GO

WITH customer_info AS
(
    SELECT
        c.customer_key,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,
        SUM(s.sales_amount) AS total_sales
    FROM gold.dim_customers AS c
    INNER JOIN gold.fact_sales AS s
        ON c.customer_key = s.customer_key
    GROUP BY
        c.customer_key,
        c.first_name,
        c.last_name,
        c.country
),

customer_percentage AS
(
    SELECT
        customer_key,
        customer_name,
        country,
        total_sales,
        SUM(total_sales) OVER () AS overall_sales
    FROM customer_info
),

customer_ranking AS
(
    SELECT
        customer_key,
        customer_name,
        country,
        total_sales,
        overall_sales,

        CAST(
            ROUND(
                CAST(total_sales AS DECIMAL(18,2))
                / NULLIF(overall_sales, 0) * 100,
                2
            ) AS DECIMAL(10,2)
        ) AS sales_percentage,

        DENSE_RANK() OVER (
            ORDER BY total_sales DESC
        ) AS customer_revenue_rank

    FROM customer_percentage
)

SELECT
    customer_key,
    customer_name,
    country,
    total_sales,
    overall_sales,
    sales_percentage,
    customer_revenue_rank,

    CASE
        WHEN sales_percentage >= 5 THEN 'High Contributor'
        WHEN sales_percentage >= 1 THEN 'Medium Contributor'
        ELSE 'Low Contributor'
    END AS revenue_segment

FROM customer_ranking
ORDER BY customer_revenue_rank ASC;
