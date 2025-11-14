import json
import random
from datetime import datetime, timedelta

random.seed(42)

first_names = [
    "Avery", "Jordan", "Taylor", "Morgan", "Riley", "Sydney", "Peyton", "Dakota", "Rowan", "Skyler",
    "Harper", "Quinn", "Reese", "Ellis", "Casey", "Jamie", "Emerson", "Finley", "Hayden", "Lennon",
    "Remy", "Sage", "Sawyer", "Sloane", "Tatum"
]

last_names = [
    "Anders", "Bennett", "Chambers", "Dawson", "Ellington", "Foster", "Grayson", "Holloway", "Iverson", "Jensen",
    "Kingsley", "Langley", "Monroe", "Nolan", "Oakley", "Prescott", "Ramsey", "Sterling", "Thatcher", "Vaughn",
    "Whitaker", "Winslow", "York", "Zimmer", "Carson"
]

street_names = [
    "Willow", "Maple", "Cedar", "Juniper", "Aspen", "Birch", "Pine", "Cypress", "Elm", "Hawthorn",
    "Laurel", "Magnolia", "Sycamore", "Spruce", "Grove", "Orchard", "Summit", "Ridge", "Park", "River"
]

street_suffixes = ["St", "Ave", "Blvd", "Ln", "Rd", "Terrace", "Way", "Place"]

locations = [
    ("Brookmont", "Illinois"),
    ("Lakeshire", "Minnesota"),
    ("Silverfield", "Colorado"),
    ("Havenport", "Oregon"),
    ("Northvale", "Virginia"),
    ("Ridgemont", "Utah"),
    ("Clearwater", "Maine"),
    ("Stonebrook", "Georgia"),
    ("Fairgrove", "Ohio"),
    ("Harborview", "Washington"),
    ("Echo Ridge", "Montana"),
    ("Pinecrest", "Vermont"),
    ("Southpoint", "Texas"),
    ("Briarwood", "Indiana"),
    ("Meadowfall", "Wisconsin")
]

categories = {
    "Electronics": [
        ("Noise-Cancelling Headphones", 95, 220),
        ("Wireless Bluetooth Speaker", 40, 180),
        ("Smart Fitness Tracker", 60, 150),
        ("4K Streaming Stick", 35, 120),
        ("Portable Power Bank", 18, 60)
    ],
    "Home & Kitchen": [
        ("Stainless Steel Cookware Set", 80, 240),
        ("Automatic Coffee Maker", 70, 200),
        ("Memory Foam Pillow", 25, 80),
        ("Air Purifier", 90, 260),
        ("Cordless Vacuum Cleaner", 110, 280)
    ],
    "Fashion": [
        ("Classic Denim Jacket", 45, 140),
        ("Leather Messenger Bag", 70, 190),
        ("Running Shoes", 60, 160),
        ("Wool Blend Sweater", 55, 130),
        ("Sport Watch", 75, 210)
    ],
    "Beauty": [
        ("Hydrating Serum", 25, 90),
        ("Mineral Makeup Kit", 40, 110),
        ("Essential Oil Diffuser", 20, 70),
        ("Luxury Candle Set", 30, 85),
        ("Spa Gift Basket", 35, 120)
    ],
    "Sports": [
        ("Adjustable Dumbbell Set", 80, 260),
        ("Yoga Mat", 20, 65),
        ("Cycling Helmet", 45, 140),
        ("Hiking Backpack", 55, 170),
        ("Smart Jump Rope", 25, 80)
    ],
    "Books": [
        ("Mystery Thriller Novel", 12, 28),
        ("Hardcover Cookbook", 18, 45),
        ("Personal Growth Guide", 16, 32),
        ("Children's Story Collection", 15, 30),
        ("Historical Fiction Epic", 20, 38)
    ],
    "Toys": [
        ("STEM Building Kit", 35, 85),
        ("Interactive Plush Toy", 25, 60),
        ("Wooden Puzzle Set", 18, 45),
        ("Family Board Game", 22, 55),
        ("Creative Craft Box", 28, 65)
    ]
}

payment_methods = ["UPI", "Card", "NetBanking", "Wallet", "COD"]
delivery_statuses = ["Pending", "Shipped", "Delivered", "Cancelled"]

def random_price(min_price, max_price):
    return round(random.uniform(min_price, max_price), 2)


def random_address():
    number = random.randint(120, 9870)
    street = random.choice(street_names)
    suffix = random.choice(street_suffixes)
    return f"{number} {street} {suffix}"

start_date = datetime.now() - timedelta(days=365)
order_counter = 100000
customer_counter = 5000

for batch in range(1, 6):
    batch_data = []
    for _ in range(500):
        first = random.choice(first_names)
        last = random.choice(last_names)
        customer_id = f"CUST{customer_counter}"
        customer_counter += 1
        full_name = f"{first} {last}"
        email_name = f"{first.lower()}.{last.lower()}"
        email_domain = random.choice(["mailcity.com", "brightmail.net", "inboxlane.io", "cloudpost.co", "loopmail.app"])
        customer_email = f"{email_name}{random.randint(1, 999)}@{email_domain}"

        category = random.choice(list(categories.keys()))
        product_name, price_min, price_max = random.choice(categories[category])
        product_id = f"PROD{random.randint(2000, 9999)}"
        quantity = random.randint(1, 5)
        price_per_unit = random_price(price_min, price_max)
        total_amount = round(quantity * price_per_unit, 2)

        order_date = start_date + timedelta(days=random.randint(0, 365))
        order_id = f"ORD{order_counter}"
        order_counter += 1

        shipping_address = random_address()
        city, state = random.choice(locations)

        delivery_status = random.choices(
            population=delivery_statuses,
            weights=[0.15, 0.25, 0.55, 0.05],
            k=1
        )[0]

        rating = None
        if delivery_status == "Delivered" and random.random() < 0.65:
            rating = random.randint(1, 5)
        elif delivery_status in ("Pending", "Shipped") and random.random() < 0.15:
            rating = random.randint(1, 5)

        record = {
            "order_id": order_id,
            "customer_id": customer_id,
            "customer_name": full_name,
            "customer_email": customer_email,
            "product_id": product_id,
            "product_name": product_name,
            "category": category,
            "quantity": quantity,
            "price_per_unit": price_per_unit,
            "total_amount": total_amount,
            "payment_method": random.choice(payment_methods),
            "order_date": order_date.strftime("%Y-%m-%d"),
            "shipping_address": shipping_address,
            "city": city,
            "state": state,
            "delivery_status": delivery_status
        }

        if rating is not None:
            record["rating"] = rating

        batch_data.append(record)

    file_name = f"synthetic_orders_batch_{batch}.json"
    with open(file_name, "w", encoding="utf-8") as f:
        json.dump(batch_data, f, indent=2)

