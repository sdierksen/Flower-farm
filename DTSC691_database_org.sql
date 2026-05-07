--1lb of compost costs about $0.76. I've added a cost column to this 
--table which is simply the pounds of compost needed per stem multiplied by $0.76.
ALTER TABLE compost_requirements_cleaned
ADD compost_cost_per_season DECIMAL(8,2) GENERATED ALWAYS AS (compost_requirements_lbs * 0.76) STORED;

--gpd=gallons per day. 1 gallon of water in the farms location costs about $0.02
--I created a cost column where the gallons of water needed per day per stem is multiplied by 0.02
ALTER TABLE water_requirements_cleaned
ADD water_cost_per_day DECIMAL(8,2) GENERATED ALWAYS AS (water_requirements_gpd * 0.02) STORED;

--I updated the germination_time_days column. It was originally a range of days,
--which is difficult to deal with when trying to do mathematical operations.
--I changed it to be a single number of days that is the average of the low range
--and high range of days from the original data.
UPDATE germination_cleaned
SET germination_time_days = (
    CAST(split_part(regexp_replace(germination_time_days, '[^0-9-]', '', 'g'), '-', 1) AS NUMERIC) +
    CAST(split_part(regexp_replace(germination_time_days, '[^0-9-]', '', 'g'), '-', 2) AS NUMERIC)
	) / 2.0;

--I rounded each value to 2 decimal places.
UPDATE germination_cleaned
SET germination_time_days = ROUND (germination_time_days::NUMERIC, 2);


--I created a new table that combines the water cost per day column that I just created
--and the germination time for each stem. This will give me to total cost of water
--per stem for the entire season
CREATE TABLE water_required AS
SELECT w.flower_id, w.water_cost_per_day, g.germination_time_days
	FROM water_requirements_cleaned w
	JOIN germination_cleaned g ON w.flower_id = g.flower_id;

--ensure that the flower_id remains a foreign key in this new
--table
ALTER TABLE water_required
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);


--I changed the data type of the germination_time_days column to numberic
--so mathematical operation can be performed using it
ALTER TABLE water_required
ALTER COLUMN germination_time_days TYPE NUMERIC(8,2) 
USING germination_time_days::numeric;

--I added a cost per season column to the new water_required table
--this is calculated from the water cost per day for each stem multiplied by the germination time
ALTER TABLE water_required
ADD water_cost_per_season DECIMAL (8,2) GENERATED ALWAYS AS (water_cost_per_day*germination_time_days) STORED;

--I updated the sq_ft column in the flower spacing data to the original value/10
--the original values in this column described the sq_ft necessary for every 10 stems
UPDATE flower_spacing_cleaned_joined
SET sq_ft = sq_ft/10;

--I created a rent price table that describes the amount of rent paid for
--each stem per season
--To find this I needed to combine the germination time and the sq_ft needed for each stem
CREATE TABLE rent_price AS
SELECT f.flower_name, f.flower_id, g.germination_time_days, s.sq_ft
	FROM flowers_cleaned f 
	JOIN flower_spacing_cleaned_joined s ON f.flower_name = s.flower_name
	JOIN germination_cleaned g ON f.flower_id = g.flower_ID
	ORDER BY germination_time_days;

--ensure flower_id remains an FK in this new table
ALTER TABLE rent_price
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);

--I changed the data type of germination_time_days to numberic
ALTER TABLE rent_price 
ALTER COLUMN germination_time_days TYPE NUMERIC(8,2) 
USING germination_time_days::numeric;

--I added a column to this table called rent_per_stem
--this column is the sq_ft required per stem multiplied by the germination time
--multiplied by $0.0483 which is the price the farmer pays per square foot
ALTER TABLE rent_price 
ADD rent_per_stem DECIMAL (8,2) GENERATED ALWAYS AS (sq_ft * germination_time_days * 0.0483) STORED;

--Create a new table that combines the number of stems produced
--per seed and the cost per seed or bulb
CREATE TABLE price_per_stem AS
SELECT s.flower_id, s.stems_produced_per_seed_or_bulb, v.cost_per_seed_or_bulb
	FROM stem_production_cleaned s
	JOIN vendors_cleaned v ON s.flower_id = v.flower_id
	ORDER BY cost_per_seed_or_bulb;

--ensure flower_id remains an FK in this new table
ALTER TABLE price_per_stem
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);

--Add a column to this new table that calculates the price 
--per stem from the vendor
ALTER TABLE price_per_stem
ADD stem_price DECIMAL (8,2) GENERATED ALWAYS AS (cost_per_seed_or_bulb/stems_produced_per_seed_or_bulb) STORED;

--create a new table that isolates the germination time of
--flower
CREATE TABLE wages_per_stem AS
SELECT flower_id, germination_time_days
	FROM germination_cleaned;

--ensure flower_id remains an FK in this new table
ALTER TABLE wages_per_stem
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);

--Change the data type to numeric
ALTER TABLE wages_per_stem 
ALTER COLUMN germination_time_days TYPE NUMERIC(8,2) 
USING germination_time_days::numeric;

--workers are payed $15/hr and there are 3 full time employees who work 40
--hours/week. 15*3 = $45 per day. 40 hours/7 days = 5.714 hours per day
-- $45*5.714 = $257.142 per day. I want this unit to be in days, because my 
--germination time is also in days. I'll divide $257.14 by the total number of stems
-- on the farm. According to the farmer, there is an average of 28,000 stems on a given day 
--I'll use these numbers * the number of germination days to 
--find the price that is payed in wages for each stem. 
ALTER TABLE wages_per_stem 
ADD wages DECIMAL (8,2) GENERATED ALWAYS AS ((germination_time_days * 257.14)/28000) STORED;

--create new table that combines all of the values that were 
--calculated in the other new tables
CREATE TABLE total_price_per_stem AS
SELECT f.flower_id, f.flower_name, c.compost_cost_per_season, w.water_cost_per_season, x.wages, r.rent_per_stem, s.stem_price
	FROM flowers_cleaned f
	JOIN compost_requirements_cleaned c ON f.flower_id = c.flower_id
	JOIN water_required w ON f.flower_id = w.flower_id
	JOIN wages_per_stem x ON f.flower_id = x.flower_id
	JOIN rent_price r ON f.flower_id = r.flower_id
	JOIN price_per_stem s ON f.flower_id = s.flower_id
	ORDER BY flower_id;

--ensure flower_id remains an FK in this new table
ALTER TABLE total_price_per_stem
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);

--create a new column that is the sum of all these values
--this will give me the total cost for each stem
ALTER TABLE total_price_per_stem
ADD total_cost_per_stem DECIMAL (8,2) GENERATED ALWAYS AS (compost_cost_per_season + water_cost_per_season + wages + rent_per_stem + stem_price) STORED;

--create a new column that is the sum column*3.5
--this will give the price that the farm will charge per stem
ALTER TABLE total_price_per_stem
ADD charged_price_per_stem DECIMAL (8,2) GENERATED ALWAYS AS ((compost_cost_per_season + water_cost_per_season + wages + rent_per_stem + stem_price)*3.5) STORED;

--AI was not used to assist with any of these queries