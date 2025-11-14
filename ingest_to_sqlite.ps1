# Ingest synthetic e-commerce datasets into a SQLite database using PowerShell.

Param(
    [string]$DatabasePath = "ecommerce.db",
    [string]$DataPattern = "synthetic_orders_batch_*.json"
)

function Write-Info($message) { Write-Host "[INFO] $message" }
function Write-Warn($message) { Write-Warning $message }
function Write-Err($message)  { Write-Error $message }

# Ensure the SQLite ADO.NET provider is available.
try {
    Add-Type -AssemblyName System.Data.SQLite -ErrorAction Stop
} catch {
    Write-Err "System.Data.SQLite assembly not found. Install the SQLite ADO.NET provider or the SQLite tools for Windows."
    return
}

try {
    $jsonFiles = Get-ChildItem -Path $DataPattern -ErrorAction Stop | Sort-Object Name
    if (-not $jsonFiles) {
        Write-Warn "No files matched pattern '$DataPattern'."
        return
    }
    Write-Info "Found $($jsonFiles.Count) JSON file(s) to ingest."
} catch {
    Write-Err "Failed to enumerate JSON files: $($_.Exception.Message)"
    return
}

$records = @()
foreach ($file in $jsonFiles) {
    Write-Info "Loading '$($file.Name)'..."
    try {
        $data = Get-Content -Path $file.FullName -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        if ($data -isnot [System.Collections.IEnumerable]) {
            throw "JSON root is not an array."
        }
        $records += $data
    } catch {
        Write-Warn "Skipping '$($file.Name)': $($_.Exception.Message)"
    }
}
Write-Info "Loaded $($records.Count) total record(s)."

if (-not $records) {
    Write-Warn "No records to ingest. Exiting."
    return
}

# Normalise and validate records
$rows = @()
foreach ($record in $records) {
    $required = @(
        "order_id","customer_id","customer_name","customer_email","product_id",
        "product_name","category","quantity","price_per_unit","total_amount",
        "payment_method","order_date","shipping_address","city","state","delivery_status"
    )

    $missing = $required | Where-Object { -not $record.PSObject.Properties[$_] }
    if ($missing) {
        Write-Warn ("Skipping record missing keys: {0}" -f ($missing -join ", "))
        continue
    }

    try {
        $quantity = [int]$record.quantity
        $pricePerUnit = [double]$record.price_per_unit
        $totalAmount = [double]$record.total_amount
        $rating = $null
        if ($record.PSObject.Properties["rating"]) {
            $rating = [int]$record.rating
        }
    } catch {
        Write-Warn ("Skipping record '{0}' due to invalid data: {1}" -f $record.order_id, $_.Exception.Message)
        continue
    }

    $rows += ,@(
        $record.order_id,
        $record.customer_id,
        $record.customer_name,
        $record.customer_email,
        $record.product_id,
        $record.product_name,
        $record.category,
        $quantity,
        $pricePerUnit,
        $totalAmount,
        $record.payment_method,
        $record.order_date,
        $record.shipping_address,
        $record.city,
        $record.state,
        $record.delivery_status,
        $rating
    )
}
Write-Info "Prepared $($rows.Count) record(s) for insertion."

try {
    $connectionString = "Data Source=$DatabasePath;Version=3;"
    $sqlConnection = New-Object System.Data.SQLite.SQLiteConnection($connectionString)
    $sqlConnection.Open()
} catch {
    Write-Err "Failed to open SQLite connection: $($_.Exception.Message)"
    return
}

try {
    $tableExistsCmd = $sqlConnection.CreateCommand()
    $tableExistsCmd.CommandText = "SELECT name FROM sqlite_master WHERE type='table' AND name='orders';"
    $exists = $tableExistsCmd.ExecuteScalar()

    if ($exists) {
        Write-Info "Table 'orders' already exists."
    } else {
        Write-Info "Creating table 'orders'..."
        $createCmd = $sqlConnection.CreateCommand()
        $createCmd.CommandText = @"
CREATE TABLE orders (
    order_id TEXT PRIMARY KEY,
    customer_id TEXT,
    customer_name TEXT,
    customer_email TEXT,
    product_id TEXT,
    product_name TEXT,
    category TEXT,
    quantity INTEGER,
    price_per_unit REAL,
    total_amount REAL,
    payment_method TEXT,
    order_date TEXT,
    shipping_address TEXT,
    city TEXT,
    state TEXT,
    delivery_status TEXT,
    rating INTEGER
);
"@
        $createCmd.ExecuteNonQuery() | Out-Null
        Write-Info "Table 'orders' created."
    }

    if ($rows.Count -eq 0) {
        Write-Warn "No valid rows to insert."
    } else {
        $insertCmd = $sqlConnection.CreateCommand()
        $insertCmd.CommandText = @"
INSERT OR REPLACE INTO orders (
    order_id,
    customer_id,
    customer_name,
    customer_email,
    product_id,
    product_name,
    category,
    quantity,
    price_per_unit,
    total_amount,
    payment_method,
    order_date,
    shipping_address,
    city,
    state,
    delivery_status,
    rating
) VALUES (
    @order_id,
    @customer_id,
    @customer_name,
    @customer_email,
    @product_id,
    @product_name,
    @category,
    @quantity,
    @price_per_unit,
    @total_amount,
    @payment_method,
    @order_date,
    @shipping_address,
    @city,
    @state,
    @delivery_status,
    @rating
);
"@

        $insertCmd.Parameters.AddRange(@(
            New-Object System.Data.SQLite.SQLiteParameter("@order_id", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@customer_id", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@customer_name", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@customer_email", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@product_id", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@product_name", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@category", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@quantity", [System.Data.DbType]::Int32),
            New-Object System.Data.SQLite.SQLiteParameter("@price_per_unit", [System.Data.DbType]::Double),
            New-Object System.Data.SQLite.SQLiteParameter("@total_amount", [System.Data.DbType]::Double),
            New-Object System.Data.SQLite.SQLiteParameter("@payment_method", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@order_date", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@shipping_address", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@city", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@state", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@delivery_status", [System.Data.DbType]::String),
            New-Object System.Data.SQLite.SQLiteParameter("@rating", [System.Data.DbType]::Int32)
        )) | Out-Null

        $transaction = $sqlConnection.BeginTransaction()

        foreach ($row in $rows) {
            for ($i = 0; $i -lt $row.Count; $i++) {
                $insertCmd.Parameters[$i].Value = $row[$i]
            }
            $insertCmd.ExecuteNonQuery() | Out-Null
        }

        $transaction.Commit()
        Write-Info "Inserted $($rows.Count) record(s) into 'orders'."
    }

    # Preview first five records
    $previewCmd = $sqlConnection.CreateCommand()
    $previewCmd.CommandText = "SELECT * FROM orders ORDER BY order_date ASC LIMIT 5;"
    $reader = $previewCmd.ExecuteReader()

    Write-Info "Previewing the first 5 record(s):"
    $counter = 0
    while ($reader.Read()) {
        $counter++
        Write-Host ("--- Row {0} ---" -f $counter)
        for ($i = 0; $i -lt $reader.FieldCount; $i++) {
            $name = $reader.GetName($i)
            $value = $reader.GetValue($i)
            Write-Host ("{0}: {1}" -f $name, $value)
        }
        Write-Host ""
    }
    $reader.Close()

} catch {
    Write-Err "SQLite operation failed: $($_.Exception.Message)"
} finally {
    if ($sqlConnection) {
        $sqlConnection.Close()
        $sqlConnection.Dispose()
    }
}
