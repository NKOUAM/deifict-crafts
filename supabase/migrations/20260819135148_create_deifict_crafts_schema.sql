
# Deifict Crafts E-Commerce Schema

## Overview
Complete e-commerce database for Deifict Crafts, a Cameroonian business selling handmade pearl accessories, woven bags, and beaded items. Supports product catalog, cart, orders with Mobile Money payment, order tracking, user accounts, and admin management.

## Tables Created

### categories
- Product categories (Handbags, Beach/Picnic Bags, Car Accessories, Jewelry, Phone Accessories, Decoration, Clothing)
- id (uuid PK), name (unique), slug (unique), description, image_url, created_at

### products
- Individual products with images, pricing in XAF, stock, weight for shipping
- id (uuid PK), category_id (FK), name, slug (unique), description, price (integer XAF), stock (integer), weight_grams (integer), images (text array), colors (text array), featured (boolean), created_at

### profiles
- Extended user profile data linked to auth.users
- id (uuid PK, FK auth.users), full_name, phone, created_at

### addresses
- Saved delivery addresses per user
- id (uuid PK), user_id (FK profiles), label, recipient_name, city, quarter, phone, is_default, created_at

### orders
- Customer orders with status tracking and tracking number
- id (uuid PK), user_id (FK profiles, nullable for guest orders), tracking_number (unique), customer_name, customer_phone, customer_city, customer_quarter, items (jsonb), subtotal, shipping_fee, total, payment_method, payment_status, order_status, created_at

### contact_messages
- Messages from the contact form / customer inquiries
- id (uuid PK), name, phone, message, is_read, created_at

## Security (RLS)
- categories, products: public read (anon+authenticated), admin write
- profiles: user can read/update own profile
- addresses: user can CRUD own addresses
- orders: user can read own orders, create orders (guest or auth), update limited
- contact_messages: anyone can insert, only authenticated admin can read
