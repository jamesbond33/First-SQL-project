-- PART I: SCHOOL ANALYSIS


-- 1. View the schools and school details tables
SELECT * FROM school_details;
SELECT * FROM schools;

-- 2. In each decade, how many schools were there that produced players?
SELECT COUNT(DISTINCT schoolID) AS shool_count, FLOOR(yearID/10) * 10 As decade  
FROM schools
GROUP BY decade
ORDER BY decade;

-- 3. What are the names of the top 5 schools that produced the most players?
SELECT sd.name_full, COUNT(DISTINCT s.playerID) AS total_player
FROM school_details sd
LEFT JOIN schools s
ON sd.schoolID = s.schoolID
GROUP BY sd.name_full
ORDER BY total_player DESC
LIMIT 5;

-- 4. For each decade, what were the names of the top 3 schools that produced the most players?
WITH s_d AS (SELECT FLOOR(s.yearID / 10) * 10 AS decade, sd.name_full, COUNT(DISTINCT s.playerID) AS num_player
			FROM schools s
			LEFT JOIN school_details sd
			ON s.schoolID = sd.schoolID
			GROUP BY decade, sd.name_full),
            
	r_t	AS  (SELECT decade, name_full, num_player,
			ROW_NUMBER() OVER(PARTITION BY decade ORDER BY num_player DESC) AS row_num
			FROM s_d)
            
SELECT decade, name_full, num_player, row_num FROM r_t
WHERE row_num <=3
ORDER BY decade DESC, row_num;


-- PART II: SALARY ANALYSIS
-- 1. View the salaries table
SELECT * FROM salaries;

-- 2. Return the top 20% of teams in terms of average annual spending
WITH cet AS (SELECT yearID, teamID, SUM(salary) AS total_salary
				FROM salaries
				GROUP BY yearID, teamID),

	tile_cet AS (SELECT teamID, AVG(total_salary) AS avg_salary,
				NTILE(5) OVER(ORDER BY AVG(total_salary) DESC) as quatile_one
				FROM cet
				GROUP BY teamID
				ORDER BY avg_salary DESC)
                
SELECT teamID, ROUND(avg_salary/1000000, 1) AS top_million FROM tile_cet
WHERE quatile_one = 1;
                
-- 3. For each team, show the cumulative sum of spending over the years
WITH cet AS (SELECT yearID, teamID, SUM(salary) AS total_salary
				FROM salaries
				GROUP BY yearID, teamID)

SELECT yearID, teamID,
ROUND(SUM(total_salary) OVER(PARTITION BY teamID ORDER BY yearID)/1000000, 1) AS cumulative
FROM cet;

-- 4. Return the first year that each team's cumulative spending surpassed 1 billion
WITH cet AS (SELECT yearID, teamID, SUM(salary) AS total_salary
				FROM salaries
				GROUP BY yearID, teamID
                ORDER BY teamID, yearID),

     cet_0 AS (SELECT yearID, teamID,
				SUM(total_salary) OVER(PARTITION BY teamID ORDER BY yearID) AS cumulative
				FROM cet),

     r_n AS (SELECT yearID, teamID, cumulative,
				ROW_NUMBER() OVER(PARTITION BY teamID ORDER BY cumulative) AS rownum
				FROM cet_0
				WHERE cumulative > 1000000000)
                
SELECT yearID, teamID, ROUND(cumulative/1000000000, 2) AS billion_row
FROM r_n
WHERE rownum = 1;



-- PART III: PLAYER CAREER ANALYSIS
-- 1. View the players table and find the number of players in the table
SELECT COUNT(DISTINCT playerID) FROM players;
SELECT * FROM players;

-- 2. For each player, calculate their age at their first game, their last game, and their career length (all in years). Sort from longest career to shortest career.
SELECT playerID, birthYear, birthMonth, birthDay, debut FROM players;

SELECT nameGiven, TIMESTAMPDIFF(YEAR, CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE), debut) AS age_begin,
TIMESTAMPDIFF(YEAR, CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE), finalGame) AS age_end,
TIMESTAMPDIFF(YEAR, debut, finalGame) AS year_diff
FROM players
ORDER BY year_diff DESC;


-- 3. What team did each player play on for their starting and ending years?
SELECT p.nameGiven, s.yearID as year_started, s.teamID AS team_started,
e.yearID AS year_end, e.teamID AS team_end FROM players p
INNER JOIN salaries s 
ON s.playerID = p.playerID
AND YEAR(p.debut) = s.yearID
INNER JOIN salaries e
ON e.playerID = p.playerID
AND YEAR(p.finalGame) = e.yearID;


-- 4. How many players started and ended on the same team and also played for over a decade?
WITH cet AS (SELECT p.nameGiven, s.yearID as year_started, s.teamID AS team_started,
				e.yearID AS year_end, e.teamID as team_end FROM players p
				INNER JOIN salaries s 
				ON s.playerID = p.playerID
				AND YEAR(p.debut) = s.yearID
				INNER JOIN salaries e
				ON e.playerID = p.playerID
				AND YEAR(p.finalGame) = e.yearID)

SELECT * FROM cet
WHERE team_started = team_end AND year_end - year_started > 10;



-- PART IV: PLAYER COMPARISON ANALYSIS
-- 1. View the players table
SELECT * FROM players;

-- 2. Which players have the same birthday?
SELECT GROUP_CONCAT(nameGiven SEPARATOR ', ') AS name_same_birthday , CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE) AS birthdate
FROM players
WHERE YEAR(CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE)) BETWEEN 1980 AND 1990
GROUP BY birthdate
ORDER BY birthdate;


-- ALternative option
WITH cet AS (SELECT nameGiven , 
                CAST(CONCAT(birthYear, '-', birthMonth, '-', birthDay) AS DATE) AS birthdate
				FROM players)
                
SELECT GROUP_CONCAT(nameGiven SEPARATOR ', ') as players, birthdate 
FROM cet
WHERE YEAR(birthdate) BETWEEN 1980 AND 1990
GROUP BY birthdate
ORDER BY birthdate;

-- 3. Create a summary table that shows for each team, what percent of players bat right, left and both
SELECT * FROM salaries;
SELECT * FROM players;

SELECT s.teamID, 
				ROUND(SUM(CASE WHEN p.bats = 'R' THEN 1 ELSE 0 END) / COUNT(p.playerID) * 100, 1) AS right_hand,  
				ROUND(SUM(CASE WHEN p.bats = 'L' THEN 1 ELSE 0 END) / COUNT(p.playerID) * 100, 1) AS left_hand, 
				ROUND(SUM(CASE WHEN p.bats = 'B' THEN 1 ELSE 0 END) / COUNT(p.playerID) * 100, 1) AS both_hands
FROM players p LEFT JOIN salaries s
ON p.playerID = s.playerID
GROUP BY s.teamID;


-- ALTERNATIVE SOLUTION WITH CET

WITH up AS (SELECT DISTINCT s.teamID, s.playerID, p.bats
           FROM salaries s LEFT JOIN players p
           ON s.playerID = p.playerID) -- unique players CTE

SELECT teamID,
		ROUND(SUM(CASE WHEN bats = 'R' THEN 1 ELSE 0 END) / COUNT(playerID) * 100, 1) AS bats_right,
        ROUND(SUM(CASE WHEN bats = 'L' THEN 1 ELSE 0 END) / COUNT(playerID) * 100, 1) AS bats_left,
        ROUND(SUM(CASE WHEN bats = 'B' THEN 1 ELSE 0 END) / COUNT(playerID) * 100, 1) AS bats_both
FROM up
GROUP BY teamID;

-- 4. How have average height and weight at debut game changed over the years, and what's the decade-over-decade difference?

WITH cet AS (SELECT FLOOR(YEAR(debut) / 10) * 10 AS decade, 
				AVG(weight) AS avg_weight, AVG(height) AS avg_height FROM players
				group by decade)

SELECT decade, 
avg_weight - LAG(avg_weight) OVER(ORDER BY decade) AS diff_avg_weight,
avg_height - LAG(avg_height) OVER(ORDER BY decade) AS diff_avg_height
FROM cet
WHERE decade IS NOT NULL;

