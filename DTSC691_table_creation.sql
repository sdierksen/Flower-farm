--making flower_id a PK ensures that other data 
--will reflect changes made here
CREATE TABLE flowers_cleaned(
flower_id INT PRIMARY KEY,
flower_name VARCHAR(50) PRIMARY KEY
);

COPY flowers_cleaned
FROM '/Users/Public/flowers_cleaned.csv'
WITH (FORMAT CSV, HEADER);

.
.
.


CREATE TABLE germination_cleaned(
flower_id INT,
germination_time_days VARCHAR(50),
germination_season VARCHAR(50)
FOREIGN KEY (flower_id) REFERENCES flowers_cleaned(flower_id)
);

COPY germination_cleaned
FROM '/Users/Public/germination_cleaned.csv'
WITH (FORMAT CSV, HEADER);

.
.
.

CREATE TABLE flower_spacing_cleaned(
flower_name VARCHAR(50),
sq_ft DECIMAL(8, 2)
);

COPY flower_spacing_cleaned
FROM '/Users/Public/flower_spacing_cleaned.csv'
WITH (FORMAT CSV, HEADER);

--Add a flower_id column so that this foreign key can reference
--the PK from the flowers_cleaned data
CREATE TABLE flower_spacing_cleaned_joined  AS
SELECT s.flower_name , s.sq_ft, f.flower_id
	FROM flower_spacing_cleaned s
	JOIN flowers_cleaned f ON f.flower_name = s.flower_name;

ALTER TABLE flower_spacing_cleaned_joined 
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);
.
.
.

CREATE TABLE compost_requirements_cleaned(
flower_id INT,
compost_requirements_lbs DECIMAL (4, 2)
FOREIGN KEY (flower_id) REFERENCES flowers_cleaned(flower_id)
);

COPY compost_requirements_cleaned
FROM '/Users/Public/compost_requirements_cleaned.csv'
WITH (FORMAT CSV, HEADER);

.
.
.

CREATE TABLE water_requirements_cleaned(
flower_id INT,
water_requirements_gpd DECIMAL(4, 2)
FOREIGN KEY (flower_id) REFERENCES flowers_cleaned(flower_id)
);

COPY water_requirements_cleaned
FROM '/Users/Public/water_requirements_cleaned.csv'
WITH (FORMAT CSV, HEADER);

.
.
.

CREATE TABLE vendors_cleaned(
vendor_ID_number VARCHAR(10),
flower_id INT,
cost_per_seed_or_bulb DECIMAL(5, 2),
seed_or_bulb VARCHAR(10)
FOREIGN KEY (flower_id) REFERENCES flowers_cleaned(flower_id)
);

COPY vendors_cleaned
FROM '/Users/Public/vendors_cleaned.csv'
WITH (FORMAT CSV, HEADER);

.
.
.

CREATE TABLE stem_production_cleaned(
flower_id INT,
flower_name VARCHAR(50),
stems_produced_per_seed_or_bulb INT
FOREIGN KEY (flower_id) REFERENCES flowers_cleaned(flower_id)
);

COPY stem_production_cleaned
FROM '/Users/Public/stem_production_cleaned.csv'
WITH (FORMAT CSV, HEADER);

.
.
.

CREATE TABLE US_pricing_cleaned(
flower_name VARCHAR(50),
avg_price_per_stem_usd DECIMAL(5, 2)
);


COPY US_pricing_cleaned
FROM '/Users/Public/US_pricing_cleaned.csv'
WITH (FORMAT CSV, HEADER);


--Add a flower_id column so that this foreign key can reference
--the PK from the flowers_cleaned data
CREATE TABLE US_pricing_cleaned_joined  AS
SELECT p.flower_name , p.avg_price_per_stem_usd, f.flower_id
	FROM US_pricing_cleaned p
	JOIN flowers_cleaned f ON f.flower_name = p.flower_name;

ALTER TABLE US_pricing_cleaned_joined 
ADD CONSTRAINT fk_flower_id 
FOREIGN KEY (flower_id) 
REFERENCES flowers_cleaned (flower_id);
--AI was not used to assist in any of my table creation 
--queries
