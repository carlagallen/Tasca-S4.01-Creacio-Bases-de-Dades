#NIVELL 1

CREATE DATABASE business;

USE business;

CREATE TABLE american_users (
id INT PRIMARY KEY,
name VARCHAR(50),
surname VARCHAR(50),
phone VARCHAR(50),
email VARCHAR(100),
birth_date DATE,
country VARCHAR(30),
city VARCHAR(50),
postal_code VARCHAR(15),
address VARCHAR(120)
);

#Miro si la variable local_infile está activada: 
SHOW GLOBAL VARIABLES LIKE 'local_infile';

#La activamos:
SET GLOBAL local_infile = 1;

#Comprobamos que se ha activado:
SHOW GLOBAL VARIABLES LIKE 'local_infile';

#Comprobamos la variable security_file:
SHOW VARIABLES LIKE 'secure_file_priv';

#Cargamos los datos de la tabla american_users:
LOAD DATA INFILE 'D:\\import\\american_users.csv'
INTO TABLE american_users
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, name, surname, phone,email, @birth_date, country, city, postal_code, address)
SET birth_date = STR_TO_DATE(@birth_date, '%b %d, %Y');

#Comprobamos que se han subido los datos correctamente:
SELECT * FROM american_users;

#Creamos la tabla european_users:
CREATE TABLE european_users (
id INT PRIMARY KEY,
name VARCHAR(50),
surname VARCHAR(50),
phone VARCHAR(50),
email VARCHAR(100),
birth_date DATE,
country VARCHAR(30),
city VARCHAR(50),
postal_code VARCHAR(15),
address VARCHAR(120)
);

#Cargamos los datos de la tabla european_users:
LOAD DATA INFILE 'D:\\import\\european_users.csv'
INTO TABLE european_users
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, name, surname, phone, email, @birth_date, country, city, postal_code, address)
SET birth_date = STR_TO_DATE(@birth_date, '%b %d, %Y');

#Comprobamos que se han subido los datos correctamente:
SELECT * FROM european_users;

#Creamos la tabla companies:
CREATE TABLE companies (
	company_id VARCHAR(15) PRIMARY KEY,
    company_name VARCHAR(150),
    phone VARCHAR(50),
    email VARCHAR(100),
    country VARCHAR(30),
    website VARCHAR(255)
    );
    
#Cargamos los datos de la tabla companies:
LOAD DATA INFILE 'D:\\import\\companies.csv'
INTO TABLE companies
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(company_id, company_name, phone, email, country, website);

#Comprobamos que se han subido los datos correctamente:
SELECT * FROM companies;

#Creamos la tabla credit_cards:
CREATE TABLE credit_cards (
	id VARCHAR(15) PRIMARY KEY,
    user_id INT,
    iban VARCHAR(50),
    pan VARCHAR(50),
    pin VARCHAR(10),
    cvv VARCHAR(10),
    track1 VARCHAR(255),
    track2 VARCHAR(255),
    expiring_date DATE
    );
    
#Cargamos la información de la tabla credit_cards:
LOAD DATA INFILE 'D:\\import\\credit_cards.csv'
INTO TABLE credit_cards
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, user_id, iban, pan, pin, cvv, track1, track2, @expiring_date)
SET expiring_date = STR_TO_DATE(@expiring_date, '%m/%d/%y');

#Comprobamos que se han subido los datos correctamente: 
SELECT * FROM credit_cards;

#Creamos la tabla products:
CREATE TABLE products (
	id INT PRIMARY KEY,
    product_name VARCHAR(100),
    price DECIMAL(10,2),
    colour VARCHAR(10),
    weight DECIMAL(5,1),
    warehouse_id VARCHAR(10)
    );

#Cargamos la información de la tabla products:
LOAD DATA INFILE 'D:\\import\\products.csv'
INTO TABLE products
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id, product_name, @price, colour, weight, warehouse_id)
SET price = REPLACE(@price, '$', '');

#Cambiamos el nombre a la columna price:
ALTER TABLE products
RENAME COLUMN price TO price_usd;

#Comprobamos que se han subido los datos correctamente: 
SELECT * FROM products;

#Creamos la tabla transactions: 
CREATE TABLE transactions (
	id VARCHAR(100) PRIMARY KEY,
    card_id VARCHAR(15),
    business_id VARCHAR(15),
    timestamp DATETIME,
    amount DECIMAL(10,2),
    declined BOOLEAN,
    product_ids VARCHAR(50),
    user_id INT,
    lat DOUBLE,
    longitude DOUBLE
    );

#Cargamos la información de la tabla transactions: 
LOAD DATA INFILE 'D:\\import\\transactions.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ';'
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(id,card_id,business_id,timestamp,amount,declined,product_ids,user_id,lat,longitude);

#Cambiamos nombre de las columnas amount y business_id de transactions:
ALTER TABLE transactions
RENAME COLUMN amount TO amount_usd;

#Comprobamos que se han subido los datos correctamente: 
SELECT * FROM transactions;

#Creamos la tabla 'users':
CREATE TABLE users LIKE american_users;

#Verificamos que se ha creado correctamente:
DESCRIBE users;

#Introducimos los datos de la tabla american_users:
INSERT INTO users 
SELECT *
FROM american_users;

#Verificamos que se han introducido bien: 
SELECT * FROM users;

#Insertamos los datos de la tabla european_users: 
INSERT INTO users 
SELECT *
FROM european_users;

#Verificamos que se han introducido bien: 
SELECT * FROM users;

#Unimos las tablas users, credit_cards y companies a la tabla transactions:
ALTER TABLE transactions 
ADD CONSTRAINT fk_transactions_users FOREIGN KEY (user_id) REFERENCES users(id),
ADD CONSTRAINT fk_transactions_creditcards FOREIGN KEY (card_id) REFERENCES credit_cards(id),
ADD CONSTRAINT fk_transactions_companies FOREIGN KEY (business_id) REFERENCES companies(company_id);


#N1. Exercici 1
#Subconsulta que mostri tots els usuaris amb més de 80 transaccions utilitzant almenys 2 taules
SELECT u.id AS user_id, u.name, u.surname
FROM users u
WHERE u.id IN (SELECT t.user_id
	FROM transactions t
	WHERE t.declined = 0
	GROUP BY t.user_id
	HAVING COUNT(t.id) > 80)
GROUP BY u.id;

#N1. Exercici 2
#Mitjana d'amount per IBAN de les targetes de crèdit a la companyia Donec Ltd, utilitza almenys 2 taules
SELECT c.company_name, cc.iban, ROUND(AVG(t.amount_usd),2) AS avg_amount
FROM transactions t
JOIN companies c ON t.business_id=c.company_id
JOIN credit_cards cc ON t.card_id=cc.id
WHERE c.company_name = 'Donec Ltd'
AND t.declined = 0
GROUP BY cc.iban;

#NIVELL 2
#Visualizamos la tabla que queremos crear:
WITH ranked AS (
	SELECT t.card_id, t.declined,
		ROW_NUMBER() OVER (
		PARTITION BY card_id 
		ORDER BY timestamp DESC
	) AS rn 
	FROM transactions t
)
SELECT cc.id,
	CASE
		WHEN SUM(r.declined) = 3 THEN 'Inactive'
        ELSE 'Active'
	END AS state
FROM credit_cards cc
JOIN ranked r ON cc.id=r.card_id
AND r.rn <= 3
GROUP BY cc.id;

#Creamos la tabla:
CREATE TABLE credit_cards_state AS 
WITH ranked AS (
	SELECT t.card_id, t.declined,
		ROW_NUMBER() OVER (
		PARTITION BY card_id 
		ORDER BY timestamp DESC
	) AS rn 
	FROM transactions t
)
SELECT cc.id,
	CASE
		WHEN SUM(r.declined) = 3 THEN 'Inactive'
        ELSE 'Active'
	END AS state
FROM credit_cards cc
JOIN ranked r ON cc.id=r.card_id
AND r.rn <= 3
GROUP BY cc.id;

#Comprobamos que se ha creado correctamente:
SELECT * FROM credit_cards_state;

#Comprobamos mirando un card_id aleatorio que funciona bien:
SELECT * FROM transactions WHERE card_id = 'CcS-4870' ORDER BY timestamp DESC LIMIT 3;

#Hacemos que 'id' sea UNIQUE:
ALTER TABLE credit_cards_state
ADD CONSTRAINT unique_credit_id UNIQUE (id);

#Unimos la tabla credit_cards_state a la tabla credit_cards:
ALTER TABLE credit_cards_state
ADD CONSTRAINT fk_state_creditcards FOREIGN KEY (id) REFERENCES credit_cards(id);

#N2. Exercici 1
#Quantes targetes estan actives?
SELECT ccs.state, COUNT(ccs.id) AS number_of_cards
FROM credit_cards_state ccs
WHERE state = 'Active';

#NIVELL 3
#Vemos el tipo de datos que tenemos:
SELECT product_ids FROM transactions;
SELECT id FROM products;

#Creamos tabla product_transactions:
CREATE TABLE product_transactions (
	product_id INT,
    transaction_id VARCHAR(100),
    PRIMARY KEY (product_id, transaction_id)
    );

#Cargamos datos:
INSERT INTO product_transactions (product_id, transaction_id)
SELECT jt.product_id, t.id
FROM transactions t
JOIN JSON_TABLE(
	CONCAT('[',t.product_ids,']'),
    '$[*]'
    COLUMNS (
		product_id INT PATH '$'
	)
) AS jt;

#Comprobamos que se han cargado bien:  
SELECT * FROM product_transactions;


#Comprobamos un valor al azar:
SELECT product_id, transaction_id
FROM product_transactions
WHERE product_id = 30
AND transaction_id = '00045D6B-ED2E-4F2F-8186-CEE074D875D0';

#Unimos la tabla product_transactions a la tabla transactions:
ALTER TABLE product_transactions 
ADD CONSTRAINT fk_prodtrans_transactions FOREIGN KEY (transaction_id) REFERENCES transactions(id);

#Unimos la tabla product_transactions a la tabla products:
ALTER TABLE product_transactions 
ADD CONSTRAINT fk_prodtrans_products FOREIGN KEY (product_id) REFERENCES products(id);

#N3. Exercici 1
#nombre de vegades que s'ha venut cada producte
SELECT pt.product_id, COUNT(pt.transaction_id) AS count_transactions
FROM product_transactions pt
GROUP BY product_id;
