

WITH OrderSummary AS
(
    SELECT
        o.order_id,
        o.customer_id,
        EXTRACT(YEAR FROM o.ordered_at) AS order_year,
        EXTRACT(MONTH FROM o.ordered_at) AS order_month,
        SUM(oi.quantity * oi.unit_price) AS gross_order_value

    FROM orders o

    INNER JOIN order_items oi
        ON o.order_id = oi.order_id

    WHERE
        o.status <> 'Cancelled'
        AND o.ordered_at >= TIMESTAMP '2026-01-01 00:00:00'
        AND o.ordered_at < TIMESTAMP '2027-01-01 00:00:00'

    GROUP BY
        o.order_id,
        o.customer_id,
        EXTRACT(YEAR FROM o.ordered_at),
        EXTRACT(MONTH FROM o.ordered_at)
),

PaymentSummary AS
(
    SELECT
        p.order_id,
        SUM(p.amount) AS captured_payment_value

    FROM payments p

    WHERE p.status = 'Captured'

    GROUP BY p.order_id
),

MonthlySummary AS
(
    SELECT
        os.customer_id,
        os.order_year,
        os.order_month,
        COUNT(os.order_id) AS order_count,
        SUM(os.gross_order_value) AS gross_order_value,

        SUM(
            COALESCE(ps.captured_payment_value, 0)
        ) AS captured_payment_value

    FROM OrderSummary os

    LEFT JOIN PaymentSummary ps
        ON os.order_id = ps.order_id

    GROUP BY
        os.customer_id,
        os.order_year,
        os.order_month
)

SELECT
    c.customer_id,
    c.name AS customer_name,
    ms.order_year,
    ms.order_month,
    ms.order_count,
    ms.gross_order_value,
    ms.captured_payment_value,

    ms.gross_order_value -
    ms.captured_payment_value AS outstanding_value

FROM MonthlySummary ms

INNER JOIN customers c
    ON ms.customer_id = c.customer_id

ORDER BY
    c.customer_id,
    ms.order_year,
    ms.order_month;
