USE companydb;

CREATE TABLE employees (
    id INT PRIMARY KEY,
    name VARCHAR(100),
    salary DECIMAL(10,2)
);

INSERT INTO employees VALUES
    (101, 'Rahul', 50000),
    (102, 'Amit', 60000),
    (103, 'Priya', 75000);

SELECT * FROM employees;