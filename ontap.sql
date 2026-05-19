-- PHẦN 1: DDL – THIẾT KẾ CSDL
CREATE DATABASE f1_championship;
USE f1_championship;

-- BẢNG 1: TEAMS
CREATE TABLE teams (
    team_id INT AUTO_INCREMENT PRIMARY KEY,
    team_name VARCHAR(100) NOT NULL,
    hq_country VARCHAR(50) NOT NULL,
    budget_cap DECIMAL(15,2) NOT NULL,
    current_rank INT DEFAULT 0
);

-- BẢNG 2: DRIVERS
CREATE TABLE drivers (
    driver_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    driver_number INT NOT NULL UNIQUE,
    nationality VARCHAR(50) NOT NULL,
    annual_salary DECIMAL(12,2) NOT NULL,
    team_id INT,
    FOREIGN KEY (team_id) REFERENCES teams(team_id)
);

-- BẢNG 3: CONSTRUCTORS_CHAMPIONSHIP
CREATE TABLE constructors_championship (
    championship_id INT AUTO_INCREMENT PRIMARY KEY,
    season_year YEAR NOT NULL,
    team_id INT,
    total_points DECIMAL(5,1) DEFAULT 0.0,
    FOREIGN KEY (team_id) REFERENCES teams(team_id)
);

-- BẢNG 4: RACES
CREATE TABLE races (
    race_id INT AUTO_INCREMENT PRIMARY KEY,
    race_name VARCHAR(100) NOT NULL,
    circuit_name VARCHAR(100) NOT NULL,
    race_date DATETIME NOT NULL,
    race_status VARCHAR(30) DEFAULT 'Scheduled'
);

-- BẢNG 5: RACE_RESULTS
CREATE TABLE race_results (
    result_id INT AUTO_INCREMENT PRIMARY KEY,
    driver_id INT,
    race_id INT,
    grid_position INT NOT NULL,
    finish_position INT,
    points_earned DECIMAL(4,1) DEFAULT 0.0,
    fastest_lap_speed DECIMAL(5,2) DEFAULT 0.00,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (race_id) REFERENCES races(race_id)
);

-- PHẦN 2: DML – INSERT, UPDATE, DELETE
-- Câu 1: INSERT dữ liệu mẫu
INSERT INTO teams (team_name, hq_country, budget_cap, current_rank)
VALUES ('Red Bull Racing','Austria',350000000,1),
       ('Mercedes','Germany',340000000,2),
       ('Ferrari','Italy',330000000,3),
       ('McLaren','UK',300000000,4),
       ('Aston Martin','UK',280000000,5);

INSERT INTO drivers (full_name, driver_number, nationality, annual_salary, team_id)
VALUES ('Max Verstappen',1,'Dutch',25000000,1),
       ('Lewis Hamilton',44,'British',30000000,2),
       ('Charles Leclerc',16,'Monaco',20000000,3),
       ('Lando Norris',4,'British',15000000,4),
       ('Fernando Alonso',14,'Spanish',12000000,5);

INSERT INTO constructors_championship (season_year, team_id, total_points)
VALUES (2026,1,250.5),
       (2026,2,220.0),
       (2026,3,180.0),
       (2026,4,150.0),
       (2026,5,120.0);

INSERT INTO races (race_name, circuit_name, race_date, race_status)
VALUES ('Bahrain GP','Bahrain International Circuit','2026-03-10 15:00:00','Finished'),
       ('Monaco GP','Circuit de Monaco','2026-05-20 14:00:00','Scheduled'),
       ('Silverstone GP','Silverstone Circuit','2026-07-15 13:00:00','Scheduled'),
       ('Suzuka GP','Suzuka Circuit','2026-09-25 14:00:00','Scheduled'),
       ('Monza GP','Autodromo Nazionale Monza','2026-10-10 14:00:00','Scheduled');

INSERT INTO race_results (driver_id, race_id, grid_position, finish_position, points_earned, fastest_lap_speed)
VALUES (1,1,1,1,26.0,241.50),
       (2,1,2,2,18.0,239.00),
       (3,1,3,3,15.0,238.00),
       (4,1,4,NULL,0.0,0.00),
       (5,1,5,20,1.0,237.50);

-- Câu 2: UPDATE & DELETE
UPDATE drivers
SET annual_salary = annual_salary * 1.10
WHERE nationality = 'British'
  AND driver_id IN (
      SELECT driver_id
      FROM race_results
      GROUP BY driver_id
      HAVING AVG(points_earned) > 15.0
  );

DELETE FROM race_results
WHERE finish_position > 20;

-- PHẦN 3: TRUY VẤN CƠ BẢN
-- Câu 1
SELECT full_name, driver_number, nationality
FROM drivers
WHERE annual_salary > 20000000 OR nationality = 'Dutch';

-- Câu 2
SELECT team_name, hq_country
FROM teams
WHERE current_rank BETWEEN 1 AND 3
  AND (hq_country LIKE 'M%' OR hq_country LIKE 'G%');

-- Câu 3
SELECT race_id, race_name, race_date
FROM races
ORDER BY race_date DESC
LIMIT 2 OFFSET 2;

-- PHẦN 4: TRUY VẤN NÂNG CAO
-- Câu 1
SELECT d.full_name, t.team_name,
       SUM(r.points_earned) AS total_points,
       MAX(r.fastest_lap_speed) AS best_lap_speed
FROM drivers d
JOIN teams t ON d.team_id = t.team_id
JOIN race_results r ON d.driver_id = r.driver_id
GROUP BY d.driver_id;

-- Câu 2
SELECT t.team_name, SUM(r.points_earned) AS team_total_points
FROM teams t
JOIN drivers d ON t.team_id = d.team_id
JOIN race_results r ON d.driver_id = r.driver_id
GROUP BY t.team_id
HAVING team_total_points > 50;

-- Câu 3
SELECT driver_id, full_name, annual_salary
FROM drivers
WHERE annual_salary = (
    SELECT MAX(annual_salary) FROM drivers);

-- PHẦN 5: INDEX & VIEW
-- Câu 1
CREATE INDEX idx_driver_perf ON race_results (finish_position, points_earned);

-- Câu 2
CREATE VIEW view_team_financials AS
SELECT t.team_name,
       COUNT(d.driver_id) AS total_drivers,
       SUM(d.annual_salary) AS total_salary
FROM teams t
JOIN drivers d ON t.team_id = d.team_id
WHERE d.annual_salary > 0
GROUP BY t.team_id;

-- PHẦN 6: TRIGGER
-- Câu 1
DELIMITER //
CREATE TRIGGER trg_bonus_salary
AFTER INSERT ON race_results
FOR EACH ROW
BEGIN
    IF NEW.points_earned > 25 THEN
	UPDATE drivers
	SET annual_salary = annual_salary + 50000
	WHERE driver_id = NEW.driver_id;
    END IF;
END//
DELIMITER ;

-- Câu 2
DELIMITER //
CREATE TRIGGER trg_update_championship
AFTER UPDATE ON races
FOR EACH ROW
BEGIN
    IF NEW.race_status = 'Finished' THEN
        UPDATE constructors_championship cc
        JOIN drivers d ON cc.team_id = d.team_id
        JOIN race_results rr ON d.driver_id = rr.driver_id
        SET cc.total_points = cc.total_points + 10
        WHERE rr.race_id = NEW.race_id
		AND rr.finish_position = 1;
    END IF;
END//
DELIMITER ;

-- PHẦN 7: STORED PROCEDURE
-- Câu 1
DELIMITER //
CREATE PROCEDURE proc_evaluate_driver(IN p_driver_id INT)
BEGIN
    DECLARE total DECIMAL(10,2);
    SELECT SUM(points_earned) INTO total
    FROM race_results
    WHERE driver_id = p_driver_id;
    IF total > 100 THEN
        SELECT 'World Champion Class' AS evaluation;
    ELSEIF total BETWEEN 50 AND 100 THEN
        SELECT 'Podium Contender' AS evaluation;
    ELSE
        SELECT 'Midfield Driver' AS evaluation;
    END IF;
END//
DELIMITER ;

-- Câu 2
DELIMITER //
CREATE PROCEDURE proc_transfer_driver(IN p_driver_id INT, IN p_new_team_id INT)
BEGIN
    DECLARE v_old_team_id INT;
    DECLARE v_budget DECIMAL(15,2);
    DECLARE v_total_salary DECIMAL(15,2);
    START TRANSACTION;
    SELECT team_id INTO v_old_team_id
    FROM drivers WHERE driver_id = p_driver_id;
    UPDATE drivers
    SET team_id = p_new_team_id
    WHERE driver_id = p_driver_id;
END//
DELIMITER ;