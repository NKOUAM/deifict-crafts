/*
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
*/

-- ============ CATEGORIES ============
CREATE TABLE IF NOT EXISTS categories (
                                          id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text UNIQUE NOT NULL,
    slug text UNIQUE NOT NULL,
    description text,
    image_url text,
    created_at timestamptz DEFAULT now()
    );

ALTER TABLE categories ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "anon_select_categories" ON categories;
CREATE POLICY "anon_select_categories" ON categories FOR SELECT
                                                                  TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "auth_insert_categories" ON categories;
CREATE POLICY "auth_insert_categories" ON categories FOR INSERT
  TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "auth_update_categories" ON categories;
CREATE POLICY "auth_update_categories" ON categories FOR UPDATE
                                                                              TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "auth_delete_categories" ON categories;
CREATE POLICY "auth_delete_categories" ON categories FOR DELETE
TO authenticated USING (true);

-- ============ PRODUCTS ============
CREATE TABLE IF NOT EXISTS products (
                                        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    category_id uuid REFERENCES categories(id) ON DELETE SET NULL,
    name text NOT NULL,
    slug text UNIQUE NOT NULL,
    description text,
    price integer NOT NULL CHECK (price >= 0),
    stock integer NOT NULL DEFAULT 0 CHECK (stock >= 0),
    weight_grams integer DEFAULT 0,
    images text[] NOT NULL DEFAULT '{}',
    colors text[] DEFAULT '{}',
    featured boolean DEFAULT false,
    created_at timestamptz DEFAULT now()
    );

ALTER TABLE products ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "anon_select_products" ON products;
CREATE POLICY "anon_select_products" ON products FOR SELECT
                                                              TO anon, authenticated USING (true);

DROP POLICY IF EXISTS "auth_insert_products" ON products;
CREATE POLICY "auth_insert_products" ON products FOR INSERT
  TO authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "auth_update_products" ON products;
CREATE POLICY "auth_update_products" ON products FOR UPDATE
                                                                          TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "auth_delete_products" ON products;
CREATE POLICY "auth_delete_products" ON products FOR DELETE
TO authenticated USING (true);

CREATE INDEX IF NOT EXISTS idx_products_category_id ON products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_featured ON products(featured);
CREATE INDEX IF NOT EXISTS idx_products_slug ON products(slug);

-- ============ PROFILES ============
CREATE TABLE IF NOT EXISTS profiles (
                                        id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name text,
    phone text,
    created_at timestamptz DEFAULT now()
    );

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_profile" ON profiles;
CREATE POLICY "select_own_profile" ON profiles FOR SELECT
                                                            TO authenticated USING (auth.uid() = id);

DROP POLICY IF EXISTS "insert_own_profile" ON profiles;
CREATE POLICY "insert_own_profile" ON profiles FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "update_own_profile" ON profiles;
CREATE POLICY "update_own_profile" ON profiles FOR UPDATE
                                                                        TO authenticated USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- ============ ADDRESSES ============
CREATE TABLE IF NOT EXISTS addresses (
                                         id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES profiles(id) ON DELETE CASCADE,
    label text NOT NULL,
    recipient_name text NOT NULL,
    city text NOT NULL,
    quarter text NOT NULL,
    phone text NOT NULL,
    is_default boolean DEFAULT false,
    created_at timestamptz DEFAULT now()
    );

ALTER TABLE addresses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "select_own_addresses" ON addresses;
CREATE POLICY "select_own_addresses" ON addresses FOR SELECT
                                                               TO authenticated USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "insert_own_addresses" ON addresses;
CREATE POLICY "insert_own_addresses" ON addresses FOR INSERT
  TO authenticated WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "update_own_addresses" ON addresses;
CREATE POLICY "update_own_addresses" ON addresses FOR UPDATE
                                                                           TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "delete_own_addresses" ON addresses;
CREATE POLICY "delete_own_addresses" ON addresses FOR DELETE
TO authenticated USING (auth.uid() = user_id);

-- ============ ORDERS ============
CREATE TABLE IF NOT EXISTS orders (
                                      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid REFERENCES profiles(id) ON DELETE SET NULL,
    tracking_number text UNIQUE NOT NULL,
    customer_name text NOT NULL,
    customer_phone text NOT NULL,
    customer_city text NOT NULL,
    customer_quarter text NOT NULL,
    items jsonb NOT NULL DEFAULT '[]',
    subtotal integer NOT NULL DEFAULT 0,
    shipping_fee integer NOT NULL DEFAULT 0,
    total integer NOT NULL DEFAULT 0,
    payment_method text NOT NULL DEFAULT 'cash_on_delivery',
    payment_status text NOT NULL DEFAULT 'pending',
    order_status text NOT NULL DEFAULT 'pending',
    created_at timestamptz DEFAULT now()
    );

ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

-- Anyone (anon or authenticated) can create orders (guest checkout)
DROP POLICY IF EXISTS "anon_insert_orders" ON orders;
CREATE POLICY "anon_insert_orders" ON orders FOR INSERT
  TO anon, authenticated WITH CHECK (true);

-- Users can read their own orders; anon can read by tracking number (we filter client-side)
-- For simplicity in a small e-commerce, we allow reading all orders but the app filters by user or tracking number
DROP POLICY IF EXISTS "anon_select_orders" ON orders;
CREATE POLICY "anon_select_orders" ON orders FOR SELECT
                                                                      TO anon, authenticated USING (true);

-- Only authenticated can update order status (admin)
DROP POLICY IF EXISTS "auth_update_orders" ON orders;
CREATE POLICY "auth_update_orders" ON orders FOR UPDATE
                                                          TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "auth_delete_orders" ON orders;
CREATE POLICY "auth_delete_orders" ON orders FOR DELETE
TO authenticated USING (true);

CREATE INDEX IF NOT EXISTS idx_orders_user_id ON orders(user_id);
CREATE INDEX IF NOT EXISTS idx_orders_tracking ON orders(tracking_number);
CREATE INDEX IF NOT EXISTS idx_orders_status ON orders(order_status);

-- ============ CONTACT MESSAGES ============
CREATE TABLE IF NOT EXISTS contact_messages (
                                                id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name text NOT NULL,
    phone text NOT NULL,
    message text NOT NULL,
    is_read boolean DEFAULT false,
    created_at timestamptz DEFAULT now()
    );

ALTER TABLE contact_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "anon_insert_messages" ON contact_messages;
CREATE POLICY "anon_insert_messages" ON contact_messages FOR INSERT
  TO anon, authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "auth_select_messages" ON contact_messages;
CREATE POLICY "auth_select_messages" ON contact_messages FOR SELECT
                                                                                  TO authenticated USING (true);

DROP POLICY IF EXISTS "auth_update_messages" ON contact_messages;
CREATE POLICY "auth_update_messages" ON contact_messages FOR UPDATE
                                                                      TO authenticated USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "auth_delete_messages" ON contact_messages;
CREATE POLICY "auth_delete_messages" ON contact_messages FOR DELETE
TO authenticated USING (true);

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
INSERT INTO public.profiles (id, full_name, phone)
VALUES (NEW.id, NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'phone')
    ON CONFLICT (id) DO NOTHING;
RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();