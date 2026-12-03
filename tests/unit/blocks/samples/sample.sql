WITH statuses AS (
  SELECT *
  FROM (
    SELECT CASE
      WHEN active THEN 'open'
      ELSE 'closed'
    END AS status
    FROM tickets
  ) AS recent
)
SELECT * FROM statuses;

CREATE TABLE tickets (
  id INTEGER,
  active BOOLEAN
);

CREATE FUNCTION mark()
RETURNS INTEGER
LANGUAGE SQL
AS 'SELECT 1';

CREATE PROCEDURE drop_closed_tickets()
LANGUAGE SQL
BEGIN ATOMIC
  DELETE FROM tickets WHERE NOT active;
END;

BEGIN
  WHILE 1 = 0
    SELECT 1;
END;
