$firstNames = @(
    "Avery","Jordan","Taylor","Morgan","Riley","Sydney","Peyton","Dakota","Rowan","Skyler",
    "Harper","Quinn","Reese","Ellis","Casey","Jamie","Emerson","Finley","Hayden","Lennon",
    "Remy","Sage","Sawyer","Sloane","Tatum"
)

$lastNames = @(
    "Anders","Bennett","Chambers","Dawson","Ellington","Foster","Grayson","Holloway","Iverson","Jensen",
    "Kingsley","Langley","Monroe","Nolan","Oakley","Prescott","Ramsey","Sterling","Thatcher","Vaughn",
    "Whitaker","Winslow","York","Zimmer","Carson"
)

$streetNames = @(
    "Willow","Maple","Cedar","Juniper","Aspen","Birch","Pine","Cypress","Elm","Hawthorn",
    "Laurel","Magnolia","Sycamore","Spruce","Grove","Orchard","Summit","Ridge","Park","River"
)

$streetSuffixes = @("St","Ave","Blvd","Ln","Rd","Terrace","Way","Place")

$locations = @(
    @{City="Brookmont";State="Illinois"},
    @{City="Lakeshire";State="Minnesota"},
    @{City="Silverfield";State="Colorado"},
    @{City="Havenport";State="Oregon"},
    @{City="Northvale";State="Virginia"},
    @{City="Ridgemont";State="Utah"},
    @{City="Clearwater";State="Maine"},
    @{City="Stonebrook";State="Georgia"},
    @{City="Fairgrove";State="Ohio"},
    @{City="Harborview";State="Washington"},
    @{City="Echo Ridge";State="Montana"},
    @{City="Pinecrest";State="Vermont"},
    @{City="Southpoint";State="Texas"},
    @{City="Briarwood";State="Indiana"},
    @{City="Meadowfall";State="Wisconsin"}
)

$categories = @{
    "Electronics" = @(
        @{Name="Noise-Cancelling Headphones";Min=95;Max=220},
        @{Name="Wireless Bluetooth Speaker";Min=40;Max=180},
        @{Name="Smart Fitness Tracker";Min=60;Max=150},
        @{Name="4K Streaming Stick";Min=35;Max=120},
        @{Name="Portable Power Bank";Min=18;Max=60}
    )
    "Home & Kitchen" = @(
        @{Name="Stainless Steel Cookware Set";Min=80;Max=240},
        @{Name="Automatic Coffee Maker";Min=70;Max=200},
        @{Name="Memory Foam Pillow";Min=25;Max=80},
        @{Name="Air Purifier";Min=90;Max=260},
        @{Name="Cordless Vacuum Cleaner";Min=110;Max=280}
    )
    "Fashion" = @(
        @{Name="Classic Denim Jacket";Min=45;Max=140},
        @{Name="Leather Messenger Bag";Min=70;Max=190},
        @{Name="Running Shoes";Min=60;Max=160},
        @{Name="Wool Blend Sweater";Min=55;Max=130},
        @{Name="Sport Watch";Min=75;Max=210}
    )
    "Beauty" = @(
        @{Name="Hydrating Serum";Min=25;Max=90},
        @{Name="Mineral Makeup Kit";Min=40;Max=110},
        @{Name="Essential Oil Diffuser";Min=20;Max=70},
        @{Name="Luxury Candle Set";Min=30;Max=85},
        @{Name="Spa Gift Basket";Min=35;Max=120}
    )
    "Sports" = @(
        @{Name="Adjustable Dumbbell Set";Min=80;Max=260},
        @{Name="Yoga Mat";Min=20;Max=65},
        @{Name="Cycling Helmet";Min=45;Max=140},
        @{Name="Hiking Backpack";Min=55;Max=170},
        @{Name="Smart Jump Rope";Min=25;Max=80}
    )
    "Books" = @(
        @{Name="Mystery Thriller Novel";Min=12;Max=28},
        @{Name="Hardcover Cookbook";Min=18;Max=45},
        @{Name="Personal Growth Guide";Min=16;Max=32},
        @{Name="Children's Story Collection";Min=15;Max=30},
        @{Name="Historical Fiction Epic";Min=20;Max=38}
    )
    "Toys" = @(
        @{Name="STEM Building Kit";Min=35;Max=85},
        @{Name="Interactive Plush Toy";Min=25;Max=60},
        @{Name="Wooden Puzzle Set";Min=18;Max=45},
        @{Name="Family Board Game";Min=22;Max=55},
        @{Name="Creative Craft Box";Min=28;Max=65}
    )
}

$paymentMethods = @("UPI","Card","NetBanking","Wallet","COD")

function Get-DeliveryStatus {
    $roll = Get-Random -Minimum 0 -Maximum 100
    if ($roll -lt 55) {
        return "Delivered"
    } elseif ($roll -lt 80) {
        return "Shipped"
    } elseif ($roll -lt 95) {
        return "Pending"
    } else {
        return "Cancelled"
    }
}

$startDate = (Get-Date).AddDays(-365)
$orderCounter = 100000
$customerCounter = 5000

function Get-RandomPrice([double]$min,[double]$max) {
    $rand = Get-Random
    $range = $max - $min
    $value = $min + ($rand / [int]::MaxValue) * $range
    return [Math]::Round($value, 2)
}

function Get-RandomAddress {
    $number = Get-Random -Minimum 120 -Maximum 9871
    $street = Get-Random -InputObject $streetNames
    $suffix = Get-Random -InputObject $streetSuffixes
    return "$number $street $suffix"
}

for ($batch = 1; $batch -le 5; $batch++) {
    $batchData = @()
    for ($i = 0; $i -lt 500; $i++) {
        $first = Get-Random -InputObject $firstNames
        $last = Get-Random -InputObject $lastNames
        $customerId = "CUST$customerCounter"
        $customerCounter++
        $fullName = "$first $last"
        $emailName = ("$first.$last").ToLower()
        $emailDomain = Get-Random -InputObject @("mailcity.com","brightmail.net","inboxlane.io","cloudpost.co","loopmail.app")
        $customerEmail = "$emailName$((Get-Random -Minimum 1 -Maximum 1000))@$emailDomain"

        $categoryKey = Get-Random -InputObject $categories.Keys
        $productInfo = Get-Random -InputObject $categories[$categoryKey]
        $minPrice = [double]((@($productInfo.Min))[0])
        $maxPrice = [double]((@($productInfo.Max))[0])
        $productId = "PROD$(Get-Random -Minimum 2000 -Maximum 10000)"
        $quantity = Get-Random -Minimum 1 -Maximum 6
        $pricePerUnit = Get-RandomPrice -min $minPrice -max $maxPrice
        $totalAmount = [Math]::Round($quantity * $pricePerUnit, 2)

        $orderDate = $startDate.AddDays((Get-Random -Minimum 0 -Maximum 366))
        $orderId = "ORD$orderCounter"
        $orderCounter++

        $location = Get-Random -InputObject $locations
        $deliveryStatus = Get-DeliveryStatus

        $rating = $null
        if ($deliveryStatus -eq "Delivered" -and (Get-Random -Minimum 0 -Maximum 100) -lt 65) {
            $rating = Get-Random -Minimum 1 -Maximum 6
        } elseif (($deliveryStatus -eq "Pending" -or $deliveryStatus -eq "Shipped") -and (Get-Random -Minimum 0 -Maximum 100) -lt 15) {
            $rating = Get-Random -Minimum 1 -Maximum 6
        }

        $record = [ordered]@{
            order_id = $orderId
            customer_id = $customerId
            customer_name = $fullName
            customer_email = $customerEmail
            product_id = $productId
            product_name = $productInfo.Name
            category = $categoryKey
            quantity = $quantity
            price_per_unit = $pricePerUnit
            total_amount = $totalAmount
            payment_method = Get-Random -InputObject $paymentMethods
            order_date = $orderDate.ToString("yyyy-MM-dd")
            shipping_address = Get-RandomAddress
            city = $location.City
            state = $location.State
            delivery_status = $deliveryStatus
        }

        if ($rating) {
            $record["rating"] = $rating
        }

        $batchData += [pscustomobject]$record
    }

    $fileName = "synthetic_orders_batch_$batch.json"
    $batchData | ConvertTo-Json -Depth 4 | Set-Content -Path $fileName -Encoding UTF8
}
