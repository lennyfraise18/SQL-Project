-- VIEW 1 : Top 10 customers - BEST performance vs Aug-2023
CREATE OR REPLACE VIEW v1_top10_customers_best_performance AS
WITH branches_with_sales_2024 AS (
    SELECT b.id_client, COUNT(DISTINCT i.id_branch) AS branches_with_sales
    FROM invoice i
    JOIN branch b USING (id_branch)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY b.id_client
),
nb_branches_per_client AS (
    SELECT id_client, COUNT(*) AS total_branches
    FROM branch
    GROUP BY id_client
),
branch_sales2024 AS (
    SELECT b.id_client, SUM(ip.quantity * p.price) AS sales2024
    FROM invoice i
    JOIN invoice_products ip USING (id_invoice)
    JOIN product p 			 USING (id_prod)
    JOIN branch b 			 USING (id_branch)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY b.id_client
),
branch_sales2023 AS (
    SELECT b.id_client, SUM(ip.quantity * p.price) AS sales2023
    FROM invoice i
    JOIN invoice_products ip USING (id_invoice)
    JOIN product p 			 USING (id_prod)
    JOIN branch b			 USING (id_branch)
    WHERE i.date >= DATE '2023-08-01' AND i.date < DATE '2023-09-01'
    GROUP BY b.id_client
)
SELECT
    c.name AS client_name,
    '%' || COALESCE(ROUND(bws.branches_with_sales * 100.0 / NULLIF(nbb.total_branches, 0), 0), 0) AS pct_branches_with_sales,
    '€' || TO_CHAR(ROUND(bs24.sales2024, 0), 'FM999G999G999') AS sales_in_august_2024, -- We consider the gross sales, no the net sales
    '%' || COALESCE(ROUND(100.0 * (bs24.sales2024 / NULLIF(bs23.sales2023, 0) - 1), 0), 0) AS pct_vs_aug23
FROM branch_sales2024 bs24
JOIN client c 						   USING (id_client)
LEFT JOIN branch_sales2023 bs23 	   USING (id_client)
LEFT JOIN branches_with_sales_2024 bws USING (id_client)
LEFT JOIN nb_branches_per_client nbb   USING (id_client)
ORDER BY (bs24.sales2024 - COALESCE(bs23.sales2023, 0)) DESC, c.name -- sort by numeric expression to avoid string ordering issues
LIMIT 10;


-- VIEW 2 : Top 10 customers - WORST performance vs Aug-2023
CREATE OR REPLACE VIEW v2_top10_customers_worst_performance AS
WITH branches_with_sales_2024 AS (
    SELECT b.id_client, COUNT(DISTINCT i.id_branch) AS branches_with_sales
    FROM invoice i
    JOIN branch b USING (id_branch)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY b.id_client
),
nb_branches_per_client AS (
    SELECT id_client, COUNT(*) AS total_branches
    FROM branch
    GROUP BY id_client
),
branch_sales2024 AS (
    SELECT b.id_client, SUM(ip.quantity * p.price) AS sales2024 
    FROM invoice i
    JOIN invoice_products ip USING (id_invoice)
    JOIN product p			 USING (id_prod)
    JOIN branch b 			 USING (id_branch)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY b.id_client
),
branch_sales2023 AS (
    SELECT b.id_client, SUM(ip.quantity * p.price) AS sales2023 
    FROM invoice i
    JOIN invoice_products ip USING (id_invoice)
    JOIN product p			 USING (id_prod)
    JOIN branch b 			 USING (id_branch)
    WHERE i.date >= DATE '2023-08-01' AND i.date < DATE '2023-09-01'
    GROUP BY b.id_client
)
SELECT
    c.name AS client_name,
    '%' || COALESCE(ROUND(bws.branches_with_sales * 100.0 / NULLIF(nbb.total_branches, 0), 0), 0) AS pct_branches_with_sales,
    '€' || TO_CHAR(ROUND(bs24.sales2024, 0), 'FM999G999G999') AS sales_in_august_2024, -- We consider the gross sales, no the net sales
    '%' || COALESCE(ROUND(100.0 * (bs24.sales2024 / NULLIF(bs23.sales2023, 0) - 1), 0), 0) AS pct_vs_aug23
FROM branch_sales2024 bs24
JOIN client c 						   USING (id_client)
LEFT JOIN branch_sales2023 bs23 	   USING (id_client)
LEFT JOIN branches_with_sales_2024 bws USING (id_client)
LEFT JOIN nb_branches_per_client nbb   USING (id_client)
ORDER BY (bs24.sales2024 - COALESCE(bs23.sales2023, 0)) ASC, c.name -- sort by numeric expression to avoid string ordering issues
LIMIT 10;

-- View 3 : Top 10 products with the best performance versus last year same month
CREATE OR REPLACE VIEW v3_top10_products_best_performance AS
WITH sales_2024 AS (
  SELECT ip.id_prod, p.name AS productname,
         SUM(ip.quantity * p.price) AS sales2024
  FROM invoice i
  JOIN invoice_products ip ON i.id_invoice = ip.id_invoice
  JOIN product p           ON p.id_prod    = ip.id_prod
  WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
  GROUP BY ip.id_prod, p.name
),
sales_2023 AS (
  SELECT ip.id_prod,
         SUM(ip.quantity * p.price) AS sales2023
  FROM invoice i
  JOIN invoice_products ip ON i.id_invoice = ip.id_invoice
  JOIN product p           ON p.id_prod    = ip.id_prod
  WHERE i.date >= DATE '2023-08-01' AND i.date < DATE '2023-09-01'
  GROUP BY ip.id_prod
),
topclient AS (
  SELECT id_prod, clientname
  FROM (
    SELECT ip.id_prod, c.name AS clientname,
           SUM(ip.quantity * p.price) AS clientsales,
           ROW_NUMBER() OVER (
             PARTITION BY ip.id_prod
             ORDER BY SUM(ip.quantity * p.price) DESC, c.name ASC
           ) AS row_number
    FROM invoice i
    JOIN invoice_products ip ON i.id_invoice = ip.id_invoice
    JOIN product p           ON p.id_prod    = ip.id_prod
    JOIN branch b            ON b.id_branch  = i.id_branch
    JOIN client c            ON c.id_client  = b.id_client
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY ip.id_prod, c.name
  ) t
  WHERE row_number = 1
)
SELECT
  s24.productname AS product_name,
  '€' || TO_CHAR(s24.sales2024, 'FM999G999G999')                           		      AS sales_in_august,
  '%' || COALESCE(ROUND(100.0 * (s24.sales2024 / NULLIF(s23.sales2023,0) - 1), 0), 0) AS pct_vs_Aug_2023,
  COALESCE(tc.clientname, 'No sales')                                      			  AS top_client
FROM sales_2024 s24
LEFT JOIN sales_2023 s23 ON s23.id_prod = s24.id_prod
LEFT JOIN topclient tc   ON tc.id_prod  = s24.id_prod
ORDER BY (s24.sales2024 - COALESCE(s23.sales2023,0)) DESC -- We order by raw sales increase in nominal, not by growth
LIMIT 10;

-- View 4 : Top 10 products with the worst performance versus last year same month
CREATE OR REPLACE VIEW v4_top10_products_worst_performance AS
WITH sales_2024 AS (
  SELECT ip.id_prod, p.name AS productname,
         SUM(ip.quantity * p.price) AS sales2024
  FROM invoice i
  JOIN invoice_products ip ON i.id_invoice = ip.id_invoice
  JOIN product p           ON p.id_prod    = ip.id_prod
  WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
  GROUP BY ip.id_prod, p.name
),
sales_2023 AS (
  SELECT ip.id_prod,
         SUM(ip.quantity * p.price) AS sales2023
  FROM invoice i
  JOIN invoice_products ip ON i.id_invoice = ip.id_invoice
  JOIN product p           ON p.id_prod    = ip.id_prod
  WHERE i.date >= DATE '2023-08-01' AND i.date < DATE '2023-09-01'
  GROUP BY ip.id_prod
),
topclient AS (
  SELECT id_prod, clientname
  FROM (
    SELECT ip.id_prod, c.name AS clientname,
           SUM(ip.quantity * p.price) AS clientsales,
           ROW_NUMBER() OVER (
             PARTITION BY ip.id_prod
             ORDER BY SUM(ip.quantity * p.price) DESC, c.name ASC
           ) AS row_number
    FROM invoice i
    JOIN invoice_products ip ON i.id_invoice = ip.id_invoice
    JOIN product p           ON p.id_prod    = ip.id_prod
    JOIN branch b            ON b.id_branch  = i.id_branch
    JOIN client c            ON c.id_client  = b.id_client
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY ip.id_prod, c.name
  ) t
  WHERE row_number = 1
)
SELECT
  s24.productname AS product_name,
  '€' || TO_CHAR(s24.sales2024, 'FM999G999G999')                                      AS sales_in_august,
  '%' || COALESCE(ROUND(100.0 * (s24.sales2024 / NULLIF(s23.sales2023,0) - 1), 0), 0) AS pct_vs_Aug_2023,
  COALESCE(tc.clientname, 'No sales')                                                 AS top_client
FROM sales_2024 s24
LEFT JOIN sales_2023 s23 ON s23.id_prod = s24.id_prod
LEFT JOIN topclient tc   ON tc.id_prod  = s24.id_prod
ORDER BY (s24.sales2024 - COALESCE(s23.sales2023,0)) ASC -- We order by raw sales increase in nominal, not by growth
LIMIT 10;


-- VIEW 5 Top 10 Client-Product Combinations with Best Profitability
CREATE OR REPLACE VIEW v5_top10_client_product_best_profitability AS
WITH client_prod_sales AS (
SELECT c.name AS client_name,
	   p.name AS product_name,
	   SUM(quantity*price) AS total_amount,
	   SUM(COALESCE(discount,0)*quantity*price) AS discount_amount,
	   SUM(quantity*cost) 	AS total_cost
FROM client c
INNER JOIN branch b 		   USING(id_client)
INNER JOIN invoice i 		   USING(id_branch)
INNER JOIN invoice_products ip USING(id_invoice)
INNER JOIN product p 		   USING(id_prod)
WHERE date >= DATE '2024-08-01' AND date < DATE '2024-09-01'
GROUP BY 1,2
)
SELECT client_name,
	   product_name,
	   '€'|| TO_CHAR(total_amount, 'FM999G999') as sales_in_august, -- We consider the gross sales, no the net sales
   	   '%'|| COALESCE(ROUND((discount_amount / NULLIF(total_amount, 0)) * 100, 2), 0) AS pct_discount,
	   '%'|| COALESCE(ROUND(100*(total_amount-discount_amount-total_cost)/NULLIF(total_amount,0),2),0)  AS pct_profitability
FROM client_prod_sales 
ORDER BY (total_amount-discount_amount-total_cost)/NULLIF(total_amount,0) DESC, total_amount DESC -- sorted by numeric expression to avoid string ordering issues
LIMIT 10;

-- View 6: Top 10 Client-Product Combinations with Worst Profitability
CREATE OR REPLACE VIEW v6_top10_client_product_worst_profitability AS
WITH client_prod_sales AS (
SELECT c.name AS client_name,
	   p.name AS product_name,
	   SUM(quantity*price) AS total_amount,
	   SUM(COALESCE(discount,0)*quantity*price) AS discount_amount,
	   SUM(quantity*cost) 	AS total_cost
FROM client c
INNER JOIN branch b 		   USING(id_client)
INNER JOIN invoice i 		   USING(id_branch)
INNER JOIN invoice_products ip USING(id_invoice)
INNER JOIN product p 		   USING(id_prod)
WHERE date >= DATE '2024-08-01' AND date < DATE '2024-09-01'
GROUP BY 1,2
)
SELECT client_name,
	   product_name,
	   '€'|| TO_CHAR(total_amount, 'FM999G999') as sales_in_august, -- We consider the gross sales, no the net sales
   	   '%'|| COALESCE(ROUND((discount_amount / NULLIF(total_amount, 0)) * 100, 2), 0) as pct_discount,
	   '%'|| COALESCE(ROUND(100*(total_amount-discount_amount-total_cost)/NULLIF(total_amount,0),2),0)  AS pct_profitability
FROM client_prod_sales 
ORDER BY (total_amount-discount_amount-total_cost)/NULLIF(total_amount,0) ASC, total_amount ASC 
LIMIT 10;

-- View 7 : Top 10 clients with the BEST profitability in %
CREATE OR REPLACE VIEW v7_top10_clients_best_profitability AS
WITH client_sales AS (
    SELECT c.id_client,
           c.name AS client_name,
           SUM(ip.quantity * p.price) AS total_amount,
           SUM(ip.quantity * p.price * ip.discount) AS discount_amount,
           SUM(ip.quantity * p.cost) AS total_cost
    FROM client c
    INNER JOIN branch b			   USING(id_client)
    INNER JOIN invoice i		   USING(id_branch)
    INNER JOIN invoice_products ip USING(id_invoice)
    INNER JOIN product p		   USING(id_prod)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY c.id_client, c.name
),
most_bought_product AS (
    SELECT c.id_client,
           p.name AS product_name,
           SUM(ip.quantity) AS total_quantity,  -- We want the quantities, not the sales 
           ROW_NUMBER() OVER(PARTITION BY c.id_client 
                             ORDER BY SUM(ip.quantity) DESC, p.name ASC) AS rn
    FROM client c
    INNER JOIN branch b 		   USING(id_client)
    INNER JOIN invoice i 		   USING(id_branch)
    INNER JOIN invoice_products ip USING(id_invoice)
    INNER JOIN product p 		   USING(id_prod)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY c.id_client, p.name
)
SELECT cs.client_name AS name_of_the_client,
       '€' || TO_CHAR(ROUND(cs.total_amount - cs.discount_amount, 0), 'FM999G999G999') AS sales_of_the_month, -- We consider the gross sales, no the net sales
       '%' || COALESCE(ROUND(100 * cs.discount_amount / NULLIF(cs.total_amount, 0), 0), 0) AS pct_Discount_of_total_sales,
       '%' || COALESCE(ROUND(100 * (cs.total_amount - cs.discount_amount - cs.total_cost) / NULLIF(cs.total_amount, 0), 0), 0) AS pct_Profitability,
       mbp.product_name AS Most_bought_product_in_August
FROM client_sales cs
LEFT JOIN most_bought_product mbp ON cs.id_client = mbp.id_client AND mbp.rn = 1
ORDER BY ((cs.total_amount - cs.discount_amount - cs.total_cost) / NULLIF(cs.total_amount, 0)) DESC -- sort by numeric expression to avoid string ordering issues
LIMIT 10;

-- View 8 : Top 10 clients with the WORST profitability in %
CREATE OR REPLACE VIEW v8_top10_clients_worst_profitability AS
WITH client_sales AS (
    SELECT c.id_client,
           c.name AS client_name,
           SUM(ip.quantity * p.price) AS total_amount,
           SUM(ip.quantity * p.price * ip.discount) AS discount_amount,
           SUM(ip.quantity * p.cost) AS total_cost
    FROM client c
    INNER JOIN branch b			   USING(id_client)
    INNER JOIN invoice i		   USING(id_branch)
    INNER JOIN invoice_products ip USING(id_invoice)
    INNER JOIN product p		   USING(id_prod)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY c.id_client, c.name
),
most_bought_product AS (
    SELECT c.id_client,
           p.name AS product_name,
           SUM(ip.quantity) AS total_quantity,  -- We want the quantities, not the sales 
           ROW_NUMBER() OVER(PARTITION BY c.id_client 
                             ORDER BY SUM(ip.quantity) DESC, p.name ASC) AS rn
    FROM client c
    INNER JOIN branch b 		   USING(id_client)
    INNER JOIN invoice i 		   USING(id_branch)
    INNER JOIN invoice_products ip USING(id_invoice)
    INNER JOIN product p 		   USING(id_prod)
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY c.id_client, p.name
)
SELECT cs.client_name AS name_of_the_client,
       '€' || TO_CHAR(ROUND(cs.total_amount - cs.discount_amount, 0), 'FM999G999G999') AS sales_of_the_month, -- We consider the gross sales, no the net sales
       '%' || COALESCE(ROUND(100 * cs.discount_amount / NULLIF(cs.total_amount, 0), 0), 0) AS pct_Discount_of_total_sales,
       '%' || COALESCE(ROUND(100 * (cs.total_amount - cs.discount_amount - cs.total_cost) / NULLIF(cs.total_amount, 0), 0), 0) AS pct_Profitability,
       mbp.product_name AS Most_bought_product_in_August
FROM client_sales cs
LEFT JOIN most_bought_product mbp ON cs.id_client = mbp.id_client AND mbp.rn = 1
ORDER BY ((cs.total_amount - cs.discount_amount - cs.total_cost) / NULLIF(cs.total_amount, 0)) ASC -- sort by numeric expression to avoid string ordering issues
LIMIT 10;


-- View 9 : Top 10 SR (sales representative) with the best sales compared to LY
CREATE OR REPLACE VIEW v9_top10_sr_perf_aug AS
WITH
-- Aug-2024 gross sales per SR (sales reps only: reports_to NOT NULL)
sr_2024 AS (
  SELECT
    e.id_employee,
    e.reports_to          AS manager_id,
    SUM(ip.quantity * p.price) AS sales_gross_2024,  -- We consider the gross sales, no the net sales
    COUNT(DISTINCT b.id_client) AS num_clients,
    SUM(CASE WHEN i.date >= DATE '2024-08-17' THEN ip.quantity * p.price ELSE 0 END) AS sales_last_15d
  FROM employee e
  JOIN invoice i            ON i.id_employee = e.id_employee
  JOIN invoice_products ip  ON ip.id_invoice  = i.id_invoice
  JOIN product p            ON p.id_prod      = ip.id_prod
  JOIN branch b             ON b.id_branch    = i.id_branch
  WHERE e.reports_to IS NOT NULL
    AND i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
  GROUP BY e.id_employee, e.reports_to
),
-- Aug-2023 gross sales per SR
sr_2023 AS (
  SELECT
    e.id_employee,
    SUM(ip.quantity * p.price) AS sales_gross_2023  -- We consider the gross sales, no the net sales
  FROM employee e
  JOIN invoice i            ON i.id_employee = e.id_employee
  JOIN invoice_products ip  ON ip.id_invoice  = i.id_invoice
  JOIN product p            ON p.id_prod      = ip.id_prod
  WHERE i.date >= DATE '2023-08-01' AND i.date < DATE '2023-09-01'
  GROUP BY e.id_employee
),
-- Top client in Aug-2024 by gross € sales (tie-break A–Z)
top_client AS (
  SELECT id_employee, client_name
  FROM (
    SELECT
      e.id_employee,
      c.name AS client_name,
      SUM(ip.quantity * p.price) AS sales_amt,
      ROW_NUMBER() OVER (
        PARTITION BY e.id_employee
        ORDER BY SUM(ip.quantity * p.price) DESC, c.name ASC
      ) AS rn
    FROM employee e
    JOIN invoice i            ON i.id_employee = e.id_employee
    JOIN invoice_products ip  ON ip.id_invoice  = i.id_invoice
    JOIN product p            ON p.id_prod      = ip.id_prod
    JOIN branch b             ON b.id_branch    = i.id_branch
    JOIN client c             ON c.id_client    = b.id_client
    WHERE i.date >= DATE '2024-08-01' AND i.date < DATE '2024-09-01'
    GROUP BY e.id_employee, c.name
  ) t
  WHERE rn = 1
),
-- Manager Aug-2024 gross totals (so we can compute % of manager’s sales)
mgr_2024 AS (
  SELECT manager_id, SUM(sales_gross_2024) AS mgr_sales_gross_2024
  FROM sr_2024
  WHERE manager_id IS NOT NULL
  GROUP BY manager_id
)
SELECT
  e.name  AS salesrep_name,
  m.name  AS reports_to,
  '€' || TO_CHAR(s24.sales_gross_2024, 'FM999G999G999')                 AS Sales_of_August,
  COALESCE(tc.client_name, 'No sales')                                   AS Client_with_more_sales_in_August,
  (ROUND(100.0 * s24.sales_gross_2024 / NULLIF(ms.mgr_sales_gross_2024, 0))::int)::text || '%' AS pct_of_sales_of_the_Manager,
  s24.num_clients                                                         AS nb_of_clients,
  '€' || TO_CHAR(ROUND(s24.sales_last_15d / 15.0, 2), 'FM999G999G999D00') AS Average_sales_per_day_in_the_last_15_days_of_Aug_2024,
  (s24.sales_gross_2024 - COALESCE(s23.sales_gross_2023, 0))             AS improvement_vs_2023
FROM sr_2024 s24
LEFT JOIN sr_2023 s23   ON s23.id_employee = s24.id_employee
LEFT JOIN employee e    ON e.id_employee   = s24.id_employee
LEFT JOIN employee m    ON m.id_employee   = s24.manager_id
LEFT JOIN top_client tc ON tc.id_employee  = s24.id_employee
LEFT JOIN mgr_2024 ms   ON ms.manager_id   = s24.manager_id
ORDER BY improvement_vs_2023 DESC, e.name
LIMIT 10;

-- ADDITIONAL VIEWS --

-- View 10 : Client Loyalty segmentation
-- Calculate AOV (Average Order Value) and Repurchase Frequency
WITH client_stats AS (
   SELECT
       c.id_client,
       c.contact_name AS client_name,
       ROUND(SUM(ip.quantity * p.price * (1 - ip.discount)), 2) AS total_sales,
       COUNT(DISTINCT i.id_invoice) AS num_orders,
       ROUND(SUM(ip.quantity * p.price * (1 - ip.discount)) / NULLIF(COUNT(DISTINCT i.id_invoice), 0), 2) AS avg_order_value,
   	--Average repurchase interval (in months)= ((months_between first and last purchase) / (number of orders - 1))
       ROUND( ((EXTRACT(YEAR FROM MAX(i.date)) * 12 + EXTRACT(MONTH FROM MAX(i.date))) -
               (EXTRACT(YEAR FROM MIN(i.date)) * 12 + EXTRACT(MONTH FROM MIN(i.date))) )
               / NULLIF(COUNT(DISTINCT i.id_invoice) - 1, 0), 1) AS avg_repurchase_months
   FROM client c
   JOIN branch b ON b.id_client = c.id_client
   JOIN invoice i ON i.id_branch = b.id_branch
   JOIN invoice_products ip ON ip.id_invoice = i.id_invoice
   JOIN product p ON p.id_prod = ip.id_prod
   GROUP BY c.id_client, c.contact_name
)
--compute avg, min and max for Average Order Value and Repurchase Frequency 
SELECT
   ROUND(AVG(avg_order_value),2) AS avg_aov,
   ROUND(MIN(avg_order_value),2) AS min_aov,
   ROUND(MAX(avg_order_value),2) AS max_aov,
   ROUND(AVG(avg_repurchase_months),1) AS avg_repurchase_months,
   ROUND(MIN(avg_repurchase_months),1) AS min_repurchase_months,
   ROUND(MAX(avg_repurchase_months),1) AS max_repurchase_months
FROM client_stats;
-- Clients are classified by loyalty: High (AOV ≥ €236.44 & Repurchase ≤ 0.1), Low (AOV < €236.44 & Repurchase > 0.1), else Medium.
--use the tiers above to create view show monthly active clients, monthly AOV, and percentage of each level clients
CREATE OR REPLACE VIEW client_loyalty_segmentation AS
WITH
-- 1) Client-level metrics (fixed tier on the whole dataset)
client_tiers AS (
 SELECT
     c.id_client,
     -- AOV over all orders of the client
     ROUND(SUM(ip.quantity * p.price * (1 - ip.discount))
           / NULLIF(COUNT(DISTINCT i.id_invoice), 0), 2) AS aov,
     -- Avg months between purchases = (months_between(max,min)) / (orders-1)
     ROUND(
       (
         (EXTRACT(YEAR FROM MAX(i.date)) * 12 + EXTRACT(MONTH FROM MAX(i.date)))
       - (EXTRACT(YEAR FROM MIN(i.date)) * 12 + EXTRACT(MONTH FROM MIN(i.date)))
       ) / NULLIF(COUNT(DISTINCT i.id_invoice) - 1, 0)
     , 1) AS rep_months,
     CASE
       WHEN (ROUND(SUM(ip.quantity * p.price * (1 - ip.discount))
              / NULLIF(COUNT(DISTINCT i.id_invoice), 0), 2) >= 236.44)
        AND (ROUND(
               (
                 (EXTRACT(YEAR FROM MAX(i.date)) * 12 + EXTRACT(MONTH FROM MAX(i.date)))
               - (EXTRACT(YEAR FROM MIN(i.date)) * 12 + EXTRACT(MONTH FROM MIN(i.date)))
               ) / NULLIF(COUNT(DISTINCT i.id_invoice) - 1, 0), 1) <= 0.1)
       THEN 'High'
       WHEN (ROUND(SUM(ip.quantity * p.price * (1 - ip.discount))
              / NULLIF(COUNT(DISTINCT i.id_invoice), 0), 2) < 236.44)
        AND (ROUND(
               (
                 (EXTRACT(YEAR FROM MAX(i.date)) * 12 + EXTRACT(MONTH FROM MAX(i.date)))
               - (EXTRACT(YEAR FROM MIN(i.date)) * 12 + EXTRACT(MONTH FROM MIN(i.date)))
               ) / NULLIF(COUNT(DISTINCT i.id_invoice) - 1, 0), 1) > 0.1)
       THEN 'Low'
       ELSE 'Medium'
     END AS loyalty_tier
 FROM client c
 JOIN branch b            ON b.id_client   = c.id_client
 JOIN invoice i           ON i.id_branch   = b.id_branch
 JOIN invoice_products ip ON ip.id_invoice = i.id_invoice
 JOIN product p           ON p.id_prod     = ip.id_prod
 GROUP BY c.id_client
),
-- 2) Monthly totals (for monthly AOV & active clients)
monthly_base AS (
 SELECT
     DATE_TRUNC('month', i.date)::date AS month_start,
     COUNT(DISTINCT i.id_invoice)      AS orders_in_month,
     COUNT(DISTINCT b.id_client)       AS active_clients,
     SUM(ip.quantity * p.price * (1 - ip.discount)) AS sales_in_month
 FROM invoice i
 JOIN branch b            ON b.id_branch   = i.id_branch
 JOIN invoice_products ip ON ip.id_invoice = i.id_invoice
 JOIN product p           ON p.id_prod     = ip.id_prod
 GROUP BY 1
)
SELECT
   mb.month_start,
   mb.active_clients,
   ROUND(mb.sales_in_month / NULLIF(mb.orders_in_month, 0), 2) AS monthly_aov,
   -- pct_high: high-tier active clients this month / all active clients this month
   ROUND(
     100.0 * (
       SELECT COUNT(DISTINCT b2.id_client)
       FROM invoice i2
       JOIN branch b2      ON b2.id_branch = i2.id_branch
       JOIN client_tiers ct ON ct.id_client = b2.id_client
       WHERE DATE_TRUNC('month', i2.date)::date = mb.month_start
         AND ct.loyalty_tier = 'High'
     ) / NULLIF(mb.active_clients, 0)
   , 2) AS pct_high,
   -- pct_medium
   ROUND(
     100.0 * (
       SELECT COUNT(DISTINCT b2.id_client)
       FROM invoice i2
       JOIN branch b2      ON b2.id_branch = i2.id_branch
       JOIN client_tiers ct ON ct.id_client = b2.id_client
       WHERE DATE_TRUNC('month', i2.date)::date = mb.month_start
         AND ct.loyalty_tier = 'Medium'
     ) / NULLIF(mb.active_clients, 0)
   , 2) AS pct_medium,
   -- pct_low
   ROUND(
     100.0 * (
       SELECT COUNT(DISTINCT b2.id_client)
       FROM invoice i2
       JOIN branch b2      ON b2.id_branch = i2.id_branch
       JOIN client_tiers ct ON ct.id_client = b2.id_client
       WHERE DATE_TRUNC('month', i2.date)::date = mb.month_start
         AND ct.loyalty_tier = 'Low'
     ) / NULLIF(mb.active_clients, 0)
   , 2) AS pct_low
FROM monthly_base mb
ORDER BY mb.month_start;

--VIEW 11 : Client Retention Rate by Employee
CREATE OR REPLACE VIEW v11_Client_Retention_Rate AS
WITH
-- Count total clients for each employee in 2023
total_clients_2023 AS (
 SELECT
     e.id_employee,
     e.name,
     COUNT(DISTINCT c.id_client) AS total_clients_2023
 FROM employee e
 JOIN invoice i ON e.id_employee = i.id_employee
 JOIN branch  b ON i.id_branch   = b.id_branch
 JOIN client  c ON b.id_client   = c.id_client
 WHERE i.date >= DATE '2023-01-01' AND i.date < DATE '2024-01-01'
 GROUP BY 1, 2
),
-- Count retained clients for each employee in 2024
-- use INTERSECT to find clients present in both 2023 and 2024 by employee
RetainedClients_2024 AS (
 SELECT e.id_employee, c.id_client
 FROM employee e
 JOIN invoice i ON e.id_employee = i.id_employee
 JOIN branch  b ON i.id_branch   = b.id_branch
 JOIN client  c ON b.id_client   = c.id_client
 WHERE i.date >= DATE '2024-01-01' AND i.date < DATE '2025-01-01'
 INTERSECT
 SELECT e.id_employee, c.id_client
 FROM employee e
 JOIN invoice i ON e.id_employee = i.id_employee
 JOIN branch  b ON i.id_branch   = b.id_branch
 JOIN client  c ON b.id_client   = c.id_client
 WHERE i.date >= DATE '2023-01-01' AND i.date < DATE '2024-01-01'
)
-- Retention Rate (%) = (retained_2024 / total_2023) * 100
SELECT
   e.id_employee,
   e.name,
   COUNT(DISTINCT rc.id_client) AS total_clients_retained_2024,
   tc.total_clients_2023        AS total_clients_2023,
   CONCAT(ROUND(100.0 * COUNT(DISTINCT rc.id_client) / NULLIF(tc.total_clients_2023,0), 2), '%') AS retention_rate
FROM employee e
JOIN total_clients_2023  tc ON e.id_employee = tc.id_employee
LEFT JOIN RetainedClients_2024 rc ON e.id_employee = rc.id_employee
GROUP BY 1,2,4
-- sort by numeric expression to avoid string ordering issues
ORDER BY ROUND(100.0 * COUNT(DISTINCT rc.id_client) / NULLIF(tc.total_clients_2023,0), 2) DESC;

-- View 12 :New client acquisition rate employee
CREATE OR REPLACE VIEW v12_New_client_acquisition_rate AS
WITH NewClients AS (
 SELECT DISTINCT
     e.id_employee,
     b.id_client
 FROM invoice i
 JOIN employee e ON e.id_employee = i.id_employee
 JOIN branch   b ON i.id_branch   = b.id_branch
 WHERE i.date >= DATE '2024-01-01' AND i.date < DATE '2025-01-01'
 EXCEPT   -- use except to get New clients in 2024 per employee
 SELECT DISTINCT
     e.id_employee,
     b.id_client
 FROM invoice i
 JOIN employee e ON e.id_employee = i.id_employee
 JOIN branch   b ON i.id_branch   = b.id_branch
 WHERE i.date >= DATE '2023-01-01' AND i.date < DATE '2024-01-01'
),
-- Total distinct clients in 2024 per employee
TotalClients AS (
 SELECT
     e.id_employee,
     COUNT(DISTINCT b.id_client) AS total_clients_2024
 FROM invoice i
 JOIN employee e ON e.id_employee = i.id_employee
 JOIN branch   b ON i.id_branch   = b.id_branch
 WHERE i.date >= DATE '2024-01-01' AND i.date < DATE '2025-01-01' 
 GROUP BY e.id_employee
)
--acquisition_rate=new_clients / total_clients_2024 * 100
SELECT
   e.id_employee,
   e.name AS employee_name,
   COALESCE(tc.total_clients_2024, 0)    AS total_clients_2024,
   COALESCE(COUNT(DISTINCT nc.id_client), 0)   AS new_clients,
   ROUND( 100.0 * COALESCE(COUNT(DISTINCT nc.id_client), 0)
     / NULLIF(COALESCE(tc.total_clients_2024, 0), 0), 2)  AS acquisition_rate_pct,
   -- rank by acquisition rate first, then by absolute new clients
   RANK() OVER (ORDER BY ROUND(
         100.0 * COALESCE(COUNT(DISTINCT nc.id_client), 0)/ NULLIF(COALESCE(tc.total_clients_2024, 0), 0), 2) DESC,
       COUNT(DISTINCT nc.id_client) DESC
   )   AS acquisition_rank
FROM employee e
LEFT JOIN TotalClients tc ON tc.id_employee = e.id_employee         
LEFT JOIN NewClients  nc ON nc.id_employee = e.id_employee
GROUP BY e.id_employee, e.name, tc.total_clients_2024
ORDER BY acquisition_rate_pct DESC, new_clients DESC;



