/*
====================================================================
vw_customer_rfm.sql
Purpose: RFM scoring (Recency, Frequency, Monetary)
====================================================================
*/

USE AdventureWorks2022;
GO

IF OBJECT_ID('Mart.vw_CustomerRFM', 'V') IS NOT NULL DROP VIEW Mart.vw_CustomerRFM;
GO

CREATE VIEW Mart.vw_CustomerRFM AS
WITH MaxDate AS (
    SELECT MAX(dd.FullDate) AS MaxDataDate
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
),
RFMBase AS (
    SELECT 
        fs.CustomerSk,
        MAX(dd.FullDate) AS LastPurchaseDate,
        (SELECT MaxDataDate FROM MaxDate) AS MaxDataDate,
        COUNT(DISTINCT fs.SalesOrderId) AS Frequency,
        SUM(fs.LineTotal) AS Monetary
    FROM Mart.FactSales fs
    INNER JOIN Mart.DimDate dd ON fs.DateKey = dd.DateKey
    GROUP BY fs.CustomerSk
)
SELECT 
    b.CustomerSk,
    c.CustomerName,
    DATEDIFF(DAY, b.LastPurchaseDate, b.MaxDataDate) AS RecencyDays,
    b.Frequency,
    b.Monetary,
    NTILE(5) OVER (ORDER BY DATEDIFF(DAY, b.LastPurchaseDate, b.MaxDataDate) ASC) AS RecencyScore,
    NTILE(5) OVER (ORDER BY b.Frequency DESC) AS FrequencyScore,
    NTILE(5) OVER (ORDER BY b.Monetary DESC) AS MonetaryScore
FROM RFMBase b
INNER JOIN Mart.DimCustomer c ON b.CustomerSk = c.CustomerSk;
GO