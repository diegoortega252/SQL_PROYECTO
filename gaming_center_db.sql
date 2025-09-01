-- ===================================================================
-- Script SQL para: Gaming Center (Base de datos) 
-- Motor: MariaDB 10.4.x (XAMPP)
-- Caracteres: utf8mb4_spanish_ci (soporta tildes y ñ)
-- Zona horaria por defecto: -05:00
-- Reglas: No eliminar en cascada, llaves primarias únicas, InnoDB, normalizado 3FN
-- Comentarios detallados por línea.
-- ===================================================================

/* -------------------------
   Ajustes globales (requiere privilegios SUPER para SET GLOBAL)
   NOTA: Si no tienes permiso para SET GLOBAL en tu ambiente XAMPP,
   elimina/ignora la línea SET GLOBAL time_zone y confía en la configuración del server.
   ------------------------- */
-- Establecer la zona horaria global de la base de datos a -05:00 (Colombia).
SET GLOBAL time_zone = '-05:00'; -- define timezone global (requiere privilegios adecuados)

-- Crear la base de datos si no existe, con charset/collation que soporten español.
CREATE DATABASE IF NOT EXISTS `gaming_center` -- crear DB solo si no existe
  CHARACTER SET = utf8mb4 -- soporte emojis y caracteres latinos extendidos
  COLLATE = utf8mb4_spanish_ci; -- collation optimizada para español (acentos, ñ)

-- Usar la base de datos creada
USE `gaming_center`; -- seleccionar DB para las siguientes instrucciones

-- ---------------------------------------------------------
-- Tabla: users (usuarios: clientes y administradores)
-- Normalizada: 3FN (se separan datos de autenticación, perfil y logs)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `users` (
  `user_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK: identificador único de usuario
  `email` VARCHAR(255) NOT NULL, -- email, único
  `password_hash` VARCHAR(255) NOT NULL, -- hash seguro (bcrypt)
  `role` ENUM('customer','store_owner','admin') NOT NULL DEFAULT 'customer', -- rol
  `is_email_confirmed` TINYINT(1) NOT NULL DEFAULT 0, -- email confirmado?
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP, -- fecha creación
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, -- última actualización
  PRIMARY KEY (`user_id`), -- clave primaria única
  UNIQUE KEY `uq_users_email` (`email`) -- índice único para email
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci; -- InnoDB para FK y transacciones

-- ---------------------------------------------------------
-- Tabla: user_profiles (perfil adicional del usuario)
-- Razón: separar datos que cambian con frecuencia y mantener 3FN
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `user_profiles` (
  `profile_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `user_id` BIGINT UNSIGNED NOT NULL, -- FK a users.user_id (1:1)
  `first_name` VARCHAR(100) NULL, -- nombre
  `last_name` VARCHAR(100) NULL, -- apellido
  `phone` VARCHAR(30) NULL, -- teléfono
  `address` TEXT NULL, -- domicilio/ direcciones
  `avatar_url` VARCHAR(500) NULL, -- url imagen perfil
  `language` VARCHAR(10) NOT NULL DEFAULT 'es', -- idioma preferido
  PRIMARY KEY (`profile_id`),
  UNIQUE KEY `uq_user_profiles_userid` (`user_id`),
  CONSTRAINT `fk_user_profiles_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:1 (users -> user_profiles) ; no cascada
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: stores (tiendas / vendedores)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `stores` (
  `store_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `user_id` BIGINT UNSIGNED NOT NULL, -- FK al owner en users (1:N: un user puede tener 0..N stores)
  `store_name` VARCHAR(200) NOT NULL, -- nombre tienda
  `description` TEXT NULL, -- descripción tienda
  `rating` DECIMAL(2,1) NULL DEFAULT NULL, -- promedio rating almacenado (optimización)
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`store_id`),
  UNIQUE KEY `uq_stores_name` (`store_name`),
  CONSTRAINT `fk_stores_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (user -> stores)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: categories (categorías y subcategorías)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `categories` (
  `category_id` INT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `parent_id` INT UNSIGNED NULL, -- FK a categories.category_id (auto-relación para subcategorías)
  `name` VARCHAR(150) NOT NULL,
  `slug` VARCHAR(150) NOT NULL,
  PRIMARY KEY (`category_id`),
  UNIQUE KEY `uq_categories_slug` (`slug`),
  CONSTRAINT `fk_categories_parent` FOREIGN KEY (`parent_id`) REFERENCES `categories`(`category_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación recursiva 1:N (categoria -> subcategorías)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: products (productos)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `products` (
  `product_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `store_id` BIGINT UNSIGNED NOT NULL, -- FK a stores (1:N)
  `category_id` INT UNSIGNED NULL, -- FK a categories (1:N)
  `name` VARCHAR(255) NOT NULL, -- nombre producto
  `slug` VARCHAR(255) NOT NULL, -- slug para URL
  `description` TEXT NULL, -- descripción larga
  `price` DECIMAL(12,2) NOT NULL DEFAULT 0.00, -- precio
  `currency` CHAR(3) NOT NULL DEFAULT 'COP', -- moneda
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`product_id`),
  UNIQUE KEY `uq_products_slug_store` (`slug`,`store_id`), -- evitar slugs duplicados por tienda
  KEY `idx_products_store` (`store_id`), -- índice para búsquedas por tienda
  KEY `idx_products_category` (`category_id`), -- índice para búsquedas por categoría
  CONSTRAINT `fk_products_store` FOREIGN KEY (`store_id`) REFERENCES `stores`(`store_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación 1:N (store -> products)
  CONSTRAINT `fk_products_category` FOREIGN KEY (`category_id`) REFERENCES `categories`(`category_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (category -> products)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: product_images (imágenes de productos)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `product_images` (
  `image_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `product_id` BIGINT UNSIGNED NOT NULL, -- FK a products (1:N)
  `image_url` VARCHAR(800) NOT NULL, -- url de imagen
  `alt_text` VARCHAR(255) NULL, -- texto alternativo
  `position` INT UNSIGNED NOT NULL DEFAULT 0, -- orden de la imagen
  PRIMARY KEY (`image_id`),
  KEY `idx_product_images_product` (`product_id`),
  CONSTRAINT `fk_product_images_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (product -> product_images)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;


-- ---------------------------------------------------------
-- Tabla: inventory (gestión de stock por producto — normalizada)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inventory` (
  `inventory_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `product_id` BIGINT UNSIGNED NOT NULL, -- FK a products (1:1 principal generalmente)
  `stock` INT NOT NULL DEFAULT 0, -- cantidad disponible
  `minimum_stock` INT NOT NULL DEFAULT 0, -- alerta mínimo
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`inventory_id`),
  UNIQUE KEY `uq_inventory_product` (`product_id`),
  CONSTRAINT `fk_inventory_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:1 (product -> inventory)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: orders (pedidos)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `orders` (
  `order_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `user_id` BIGINT UNSIGNED NOT NULL, -- FK a users (1:N — un usuario tiene muchos pedidos)
  `store_id` BIGINT UNSIGNED NOT NULL, -- FK a stores (tienda que procesa el pedido)
  `order_number` VARCHAR(50) NOT NULL, -- número externo/visible del pedido
  `status` ENUM('processing','shipped','delivered','cancelled','returned') NOT NULL DEFAULT 'processing',
  `total_amount` DECIMAL(12,2) NOT NULL DEFAULT 0.00, -- total del pedido
  `currency` CHAR(3) NOT NULL DEFAULT 'COP',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`order_id`),
  UNIQUE KEY `uq_orders_order_number` (`order_number`),
  KEY `idx_orders_user` (`user_id`),
  CONSTRAINT `fk_orders_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación 1:N (user -> orders)
  CONSTRAINT `fk_orders_store` FOREIGN KEY (`store_id`) REFERENCES `stores`(`store_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (store -> orders)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: order_items (items por pedido) — relación N:M entre orders y products (a través de order_items)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `order_items` (
  `order_item_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `order_id` BIGINT UNSIGNED NOT NULL, -- FK a orders
  `product_id` BIGINT UNSIGNED NOT NULL, -- FK a products
  `quantity` INT UNSIGNED NOT NULL DEFAULT 1, -- cantidad
  `unit_price` DECIMAL(12,2) NOT NULL DEFAULT 0.00, -- precio unitario al momento de compra
  `subtotal` DECIMAL(12,2) NOT NULL DEFAULT 0.00, -- cantidad * unit_price (pre-calculado para integridad histórica)
  PRIMARY KEY (`order_item_id`),
  KEY `idx_order_items_order` (`order_id`),
  KEY `idx_order_items_product` (`product_id`),
  CONSTRAINT `fk_order_items_order` FOREIGN KEY (`order_id`) REFERENCES `orders`(`order_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación 1:N (order -> order_items)
  CONSTRAINT `fk_order_items_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (product -> order_items)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: payments (registro de pagos)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `payments` (
  `payment_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `order_id` BIGINT UNSIGNED NOT NULL, -- FK a orders (1:1 por política, aunque pueden existir varios intentos)
  `payment_method` VARCHAR(50) NOT NULL, -- e.g. PayU, Tarjeta, PSE
  `payment_reference` VARCHAR(100) NULL, -- referencia externa de pasarela
  `amount` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `status` ENUM('pending','approved','declined','refunded') NOT NULL DEFAULT 'pending',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`payment_id`),
  UNIQUE KEY `uq_payments_reference` (`payment_reference`),
  KEY `idx_payments_order` (`order_id`),
  CONSTRAINT `fk_payments_order` FOREIGN KEY (`order_id`) REFERENCES `orders`(`order_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:1/1:N (order -> payments), sin cascada
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: reviews (reseñas de productos) — solo usuarios que compraron (regla a nivel aplicación)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `reviews` (
  `review_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `product_id` BIGINT UNSIGNED NOT NULL, -- FK a products (1:N)
  `user_id` BIGINT UNSIGNED NOT NULL, -- FK a users (1:N)
  `rating` TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5), -- 1..5
  `title` VARCHAR(255) NULL,
  `comment` TEXT NULL,
  `verified_purchase` TINYINT(1) NOT NULL DEFAULT 0, -- compra verificada (aplicación debe validar)
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`review_id`),
  KEY `idx_reviews_product` (`product_id`),
  KEY `idx_reviews_user` (`user_id`),
  CONSTRAINT `fk_reviews_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación 1:N (product -> reviews)
  CONSTRAINT `fk_reviews_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (user -> reviews)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- Índice para búsqueda por rating y fecha (mejora rendimiento en listados)
CREATE INDEX IF NOT EXISTS `idx_reviews_rating_date` ON `reviews` (`rating`, `created_at`);

-- ---------------------------------------------------------
-- Tabla: carts (carrito principal por usuario) y cart_items
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `carts` (
  `cart_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `user_id` BIGINT UNSIGNED NOT NULL, -- FK a users (1:1 por usuario)
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`cart_id`),
  UNIQUE KEY `uq_carts_user` (`user_id`),
  CONSTRAINT `fk_carts_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:1 (user -> cart)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

CREATE TABLE IF NOT EXISTS `cart_items` (
  `cart_item_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `cart_id` BIGINT UNSIGNED NOT NULL, -- FK a carts
  `product_id` BIGINT UNSIGNED NOT NULL, -- FK a products
  `quantity` INT UNSIGNED NOT NULL DEFAULT 1,
  `added_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`cart_item_id`),
  KEY `idx_cart_items_cart` (`cart_id`),
  KEY `idx_cart_items_product` (`product_id`),
  CONSTRAINT `fk_cart_items_cart` FOREIGN KEY (`cart_id`) REFERENCES `carts`(`cart_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación 1:N (cart -> cart_items)
  CONSTRAINT `fk_cart_items_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (product -> cart_items)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: favorites (productos favoritos por usuario) — N:M (user <-> product)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `favorites` (
  `favorite_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, -- PK
  `user_id` BIGINT UNSIGNED NOT NULL, -- FK
  `product_id` BIGINT UNSIGNED NOT NULL, -- FK
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`favorite_id`),
  UNIQUE KEY `uq_favorite_user_product` (`user_id`,`product_id`), -- evitar repetidos
  CONSTRAINT `fk_favorites_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación N:M (users -> favorites)
  CONSTRAINT `fk_favorites_product` FOREIGN KEY (`product_id`) REFERENCES `products`(`product_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación N:M (products -> favorites)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: coupons (cupones y descuentos)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `coupons` (
  `coupon_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `code` VARCHAR(50) NOT NULL,
  `description` VARCHAR(255) NULL,
  `discount_percent` DECIMAL(5,2) NULL DEFAULT NULL, -- e.g. 10.00 = 10%
  `discount_amount` DECIMAL(12,2) NULL DEFAULT NULL, -- o cantidad fija
  `valid_from` DATETIME NULL,
  `valid_until` DATETIME NULL,
  `active` TINYINT(1) NOT NULL DEFAULT 1,
  PRIMARY KEY (`coupon_id`),
  UNIQUE KEY `uq_coupon_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- Tabla intermedia para aplicar cupones a pedidos (si aplica)
CREATE TABLE IF NOT EXISTS `order_coupons` (
  `order_coupon_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `order_id` BIGINT UNSIGNED NOT NULL,
  `coupon_id` BIGINT UNSIGNED NOT NULL,
  PRIMARY KEY (`order_coupon_id`),
  UNIQUE KEY `uq_order_coupon` (`order_id`,`coupon_id`),
  CONSTRAINT `fk_order_coupons_order` FOREIGN KEY (`order_id`) REFERENCES `orders`(`order_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE, -- relación N:M (orders <-> coupons)
  CONSTRAINT `fk_order_coupons_coupon` FOREIGN KEY (`coupon_id`) REFERENCES `coupons`(`coupon_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: notifications (notificaciones de sistema)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `notifications` (
  `notification_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NULL, -- notificación dirigida a un user (opcional)
  `store_id` BIGINT UNSIGNED NULL, -- o a una tienda
  `type` VARCHAR(100) NOT NULL, -- tipo (order_update, promo, message)
  `title` VARCHAR(255) NOT NULL,
  `message` TEXT NOT NULL,
  `is_read` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`notification_id`),
  KEY `idx_notifications_user` (`user_id`),
  KEY `idx_notifications_store` (`store_id`),
  CONSTRAINT `fk_notifications_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_notifications_store` FOREIGN KEY (`store_id`) REFERENCES `stores`(`store_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: messages (mensajería interna entre usuario y tienda)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `messages` (
  `message_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `from_user_id` BIGINT UNSIGNED NULL, -- remitente user (puede ser null si la tienda envía)
  `to_user_id` BIGINT UNSIGNED NULL, -- receptor user
  `store_id` BIGINT UNSIGNED NULL, -- receptor o remitente tienda (según flujo)
  `subject` VARCHAR(255) NULL,
  `body` TEXT NOT NULL,
  `is_read` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`message_id`),
  CONSTRAINT `fk_messages_from_user` FOREIGN KEY (`from_user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_messages_to_user` FOREIGN KEY (`to_user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_messages_store` FOREIGN KEY (`store_id`) REFERENCES `stores`(`store_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: sessions (gestión multisesión / tokens)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sessions` (
  `session_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `device` VARCHAR(200) NULL, -- descripción dispositivo
  `ip_address` VARCHAR(45) NULL,
  `token` VARCHAR(512) NOT NULL, -- token cifrado
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `last_seen` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`session_id`),
  KEY `idx_sessions_user` (`user_id`),
  CONSTRAINT `fk_sessions_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE -- relación 1:N (user -> sessions)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: tickets (soporte técnico)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tickets` (
  `ticket_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `store_id` BIGINT UNSIGNED NULL,
  `subject` VARCHAR(255) NOT NULL,
  `description` TEXT NOT NULL,
  `status` ENUM('open','in_progress','closed') NOT NULL DEFAULT 'open',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`ticket_id`),
  KEY `idx_tickets_user` (`user_id`),
  CONSTRAINT `fk_tickets_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_tickets_store` FOREIGN KEY (`store_id`) REFERENCES `stores`(`store_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;

-- ---------------------------------------------------------
-- Tabla: audit_logs (registro de logs y auditoría)
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `audit_logs` (
  `log_id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NULL,
  `action` VARCHAR(255) NOT NULL,
  `entity` VARCHAR(100) NULL,
  `entity_id` VARCHAR(100) NULL,
  `details` TEXT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`log_id`),
  KEY `idx_audit_user` (`user_id`),
  CONSTRAINT `fk_audit_user` FOREIGN KEY (`user_id`) REFERENCES `users`(`user_id`)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_spanish_ci;


-- =========================================================
-- Datos ficticios (inserts) — para verificar correcto funcionamiento
-- =========================================================

-- Insertar usuarios (clientes y dueños de tienda)
INSERT INTO `users` (`email`,`password_hash`,`role`,`is_email_confirmed`) VALUES
  ('cliente1@example.com','$2y$12$hashdeejemplo1','customer',1), -- usuario cliente
  ('tienda1_owner@example.com','$2y$12$hashdeejemplo2','store_owner',1), -- propietario tienda
  ('admin@example.com','$2y$12$hashdeejemplo3','admin',1); -- administrador

-- Perfiles
INSERT INTO `user_profiles` (`user_id`,`first_name`,`last_name`,`phone`,`address`) VALUES
  (1,'Diego','Ortiz','+57-3000000001','Calle 1 #1-01, Bogotá'),
  (2,'María','González','+57-3000000002','Calle 2 #2-02, Medellín'),
  (3,'Admin','Sistema',NULL,NULL);

-- Crear tienda asociada al user_id = 2
INSERT INTO `stores` (`user_id`,`store_name`,`description`) VALUES
  (2,'La Tienda Gamer','Tienda especializada en componentes y accesorios gamer.');

-- Categorías ejemplo
INSERT INTO `categories` (`parent_id`,`name`,`slug`) VALUES
  (NULL,'PCs y Laptops','pcs-laptops'),
  (NULL,'Consolas','consolas'),
  (1,'PC Gamer','pc-gamer'); -- subcategoría de PCs (parent_id = 1)

-- Productos de ejemplo (store_id = 1)
INSERT INTO `products` (`store_id`,`category_id`,`name`,`slug`,`description`,`price`) VALUES
  (1,3,'PC Gamer Ryzen 7','pc-gamer-ryzen7','PC potente con RTX y 16GB RAM',4500000.00),
  (1,2,'Control Inalámbrico Pro','control-pro','Control inalámbrico para consolas',250000.00);

-- Imágenes de productos
INSERT INTO `product_images` (`product_id`,`image_url`,`alt_text`,`position`) VALUES
  (1,'https://example.com/images/pc1.jpg','PC Gamer frontal',1),
  (1,'https://example.com/images/pc1-2.jpg','PC Gamer lateral',2),
  (2,'https://example.com/images/control1.jpg','Control Pro',1);

-- Inventario
INSERT INTO `inventory` (`product_id`,`stock`,`minimum_stock`) VALUES
  (1,10,2),
  (2,50,5);

-- Crear carrito para user 1
INSERT INTO `carts` (`user_id`) VALUES (1);

-- Agregar item al carrito
INSERT INTO `cart_items` (`cart_id`,`product_id`,`quantity`) VALUES
  (1,1,1),
  (1,2,2);

-- Favoritos
INSERT INTO `favorites` (`user_id`,`product_id`) VALUES
  (1,1);

-- Reviews (usuario 1 reseñando producto 1)
INSERT INTO `reviews` (`product_id`,`user_id`,`rating`,`title`,`comment`,`verified_purchase`) VALUES
  (1,1,5,'Excelente','Funcionamiento impecable, gran relación calidad-precio',1);

-- Crear un pedido de ejemplo
INSERT INTO `orders` (`user_id`,`store_id`,`order_number`,`status`,`total_amount`) VALUES
  (1,1,'ORD-20250901-0001','processing',4750000.00);

-- Obtener order_id recién creada para inserts posteriores (asumir id = 1 en ambiente nuevo)
-- Items del pedido
INSERT INTO `order_items` (`order_id`,`product_id`,`quantity`,`unit_price`,`subtotal`) VALUES
  (1,1,1,4500000.00,4500000.00),
  (1,2,1,250000.00,250000.00);

-- Payment de ejemplo
INSERT INTO `payments` (`order_id`,`payment_method`,`payment_reference`,`amount`,`status`) VALUES
  (1,'PayU','PAYREF-0001',4750000.00,'approved');

-- Notificación de ejemplo
INSERT INTO `notifications` (`user_id`,`type`,`title`,`message`) VALUES
  (1,'order_update','Pedido procesado','Tu pedido ORD-20250901-0001 ha pasado a proceso de preparación.');

-- Mensaje entre usuario y tienda
INSERT INTO `messages` (`from_user_id`,`to_user_id`,`store_id`,`subject`,`body`) VALUES
  (1,2,1,'Consulta producto','¿Tienen garantía de 1 año para el PC?');

-- Sesión ejemplo (multisesión)
INSERT INTO `sessions` (`user_id`,`device`,`ip_address`,`token`) VALUES
  (1,'Chrome - Windows 10','190.123.45.67','tokentest123');

-- Ticket de soporte ejemplo
INSERT INTO `tickets` (`user_id`,`subject`,`description`,`status`) VALUES
  (1,'Problema con pago','Mi pago fue rechazado aunque se descontó el dinero','open');

-- Audit log ejemplo
INSERT INTO `audit_logs` (`user_id`,`action`,`entity`,`entity_id`,`details`) VALUES
  (1,'login','users','1','Inicio de sesión exitoso desde IP 190.123.45.67');

-- =========================================================
-- Fin de inserts de prueba
-- =========================================================

/* ---------------------------------------------------------
   Resumen de buenas prácticas aplicadas:
   - Charset utf8mb4 y collation utf8mb4_spanish_ci para español y emojis.
   - InnoDB para integridad referencial y transacciones.
   - Índices en columnas utilizadas en búsquedas (category_id, store_id, user_id, slug).
   - UNIQUE constraints para campos clave (email, order_number, coupon code).
   - No se utilizan ON DELETE CASCADE; se aplica ON DELETE RESTRICT para evitar borrados accidentales.
   - Relaciones normalizadas hasta 3FN (datos repetitivos extraídos a tablas relacionadas).
   --------------------------------------------------------- */

-- ---------------------------------------------------------
-- Bloque final: listar tipos de relaciones entre tablas y campos relacionados
-- (Se solicita explícitamente al final del script)
-- ---------------------------------------------------------
/*
RELACIONES EN LA BASE DE DATOS (Listado):
1) users (user_id) 1 --- N stores (store_id)          [fk_stores_user]        -> campo: stores.user_id
2) users (user_id) 1 --- 1 user_profiles (profile_id) [fk_user_profiles_user] -> campo: user_profiles.user_id
3) stores (store_id) 1 --- N products (product_id)    [fk_products_store]     -> campo: products.store_id
4) categories (category_id) 1 --- N products          [fk_products_category]  -> campo: products.category_id
5) products (product_id) 1 --- N product_images       [fk_product_images_product] -> campo: product_images.product_id
6) products (product_id) 1 --- 1 inventory            [fk_inventory_product]  -> campo: inventory.product_id (1:1 lógico)
7) users (user_id) 1 --- N orders (order_id)         [fk_orders_user]        -> campo: orders.user_id
8) stores (store_id) 1 --- N orders                   [fk_orders_store]       -> campo: orders.store_id
9) orders (order_id) 1 --- N order_items              [fk_order_items_order]  -> campo: order_items.order_id
10) products (product_id) 1 --- N order_items         [fk_order_items_product]-> campo: order_items.product_id
11) orders (order_id) 1 --- N payments                [fk_payments_order]     -> campo: payments.order_id
12) products (product_id) 1 --- N reviews             [fk_reviews_product]    -> campo: reviews.product_id
13) users (user_id) 1 --- N reviews                   [fk_reviews_user]       -> campo: reviews.user_id
14) users (user_id) 1 --- 1 carts                      [fk_carts_user]         -> campo: carts.user_id
15) carts (cart_id) 1 --- N cart_items                 [fk_cart_items_cart]    -> campo: cart_items.cart_id
16) products (product_id) 1 --- N cart_items           [fk_cart_items_product] -> campo: cart_items.product_id
17) users (user_id) N --- M products via favorites    [fk_favorites_user, fk_favorites_product] -> favorites(user_id,product_id)
18) orders (order_id) N --- M coupons via order_coupons [fk_order_coupons_order, fk_order_coupons_coupon]
19) users (user_id) 1 --- N notifications              [fk_notifications_user] -> notifications.user_id
20) stores (store_id) 1 --- N notifications             [fk_notifications_store] -> notifications.store_id
21) users (user_id) 1 --- N messages sent/received     [fk_messages_from_user, fk_messages_to_user] -> messages.from_user_id, to_user_id
22) stores (store_id) 1 --- N messages                 [fk_messages_store]     -> messages.store_id
23) users (user_id) 1 --- N sessions                   [fk_sessions_user]      -> sessions.user_id
24) users (user_id) 1 --- N tickets                    [fk_tickets_user]       -> tickets.user_id
25) stores (store_id) 1 --- N tickets                   [fk_tickets_store]      -> tickets.store_id
26) users (user_id) 1 --- N audit_logs                 [fk_audit_user]         -> audit_logs.user_id

-- Todos los FKs usan ON DELETE RESTRICT (no eliminación en cascada) y ON UPDATE CASCADE.
-- Tipos de relación generales: 
--  - 1:1 -> users:user_profiles, products:inventory (en la práctica)
--  - 1:N -> user->stores, store->products, product->images, order->order_items, etc.
--  - N:M -> users<->products (favorites), orders<->coupons (order_coupons)
*/
