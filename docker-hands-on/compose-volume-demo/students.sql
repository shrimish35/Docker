USE companydb;

CREATE TABLE students (
    id INT PRIMARY KEY,
    name VARCHAR(100)
);

INSERT INTO students VALUES
    (1, 'Rahul'),
    (2, 'Amit');

SELECT * FROM students;