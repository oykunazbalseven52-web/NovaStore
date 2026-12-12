"""Generate the NovaStoreDB ER diagram (Crow's Foot notation) as a high-resolution PNG.

Schema source: sql/02_create_tables.sql
Usage: python3 scripts/generate_erd.py
"""
import os
import shutil

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Rectangle, Circle

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_NAME = "OykunazBalseven_NovaStore_Proje.png"
OUT_MAIN = os.path.join(ROOT, "diagrams", OUT_NAME)
OUT_COPY = os.path.join(ROOT, "delivery", OUT_NAME)

# Visual constants (data units; figure is 16 x 9 inches -> 4800 x 2700 px at 300 dpi)
BOX_W = 3.6
HEADER_H = 0.55
ROW_H = 0.42
LINE_COLOR = "#37474F"
HEADER_COLOR = "#2E4A62"
BORDER_COLOR = "#2E4A62"
ROW_ALT = "#F4F6F8"
FONT = "DejaVu Sans"

# Table definitions: name -> (x, y_top, columns). Column = (key marker, name, type).
TABLES = {
    "Customers": (0.6, 7.6, [
        ("PK", "CustomerID", "INT IDENTITY(1,1)"),
        ("", "FullName", "VARCHAR(50)"),
        ("", "City", "VARCHAR(20)"),
        ("UQ", "Email", "VARCHAR(100)"),
    ]),
    "Orders": (6.2, 7.6, [
        ("PK", "OrderID", "INT IDENTITY(1,1)"),
        ("FK", "CustomerID", "INT"),
        ("", "OrderDate", "DATETIME"),
        ("", "TotalAmount", "DECIMAL(10,2)"),
    ]),
    "OrderDetails": (11.8, 7.6, [
        ("PK", "DetailID", "INT IDENTITY(1,1)"),
        ("FK", "OrderID", "INT"),
        ("FK", "ProductID", "INT"),
        ("", "Quantity", "INT"),
    ]),
    "Categories": (6.2, 3.9, [
        ("PK", "CategoryID", "INT IDENTITY(1,1)"),
        ("", "CategoryName", "VARCHAR(50)"),
    ]),
    "Products": (11.8, 3.9, [
        ("PK", "ProductID", "INT IDENTITY(1,1)"),
        ("", "ProductName", "VARCHAR(100)"),
        ("", "Price", "DECIMAL(10,2)"),
        ("", "Stock", "INT"),
        ("FK", "CategoryID", "INT"),
    ]),
}

MARKER_COLORS = {"PK": "#B8860B", "FK": "#1565C0", "UQ": "#6A1B9A"}


def box_height(name):
    return HEADER_H + ROW_H * len(TABLES[name][2])


def draw_table(ax, name):
    """Draw one table box with header and column rows."""
    x, top, cols = TABLES[name]
    h = box_height(name)
    # Rows background
    for i, (key, col, typ) in enumerate(cols):
        ry = top - HEADER_H - ROW_H * (i + 1)
        ax.add_patch(Rectangle((x, ry), BOX_W, ROW_H,
                               facecolor=ROW_ALT if i % 2 else "white",
                               edgecolor="none", zorder=2))
        cy = ry + ROW_H / 2
        if key:
            ax.text(x + 0.12, cy, key, fontsize=8, fontweight="bold",
                    color=MARKER_COLORS[key], va="center", ha="left",
                    family=FONT, zorder=4)
        ax.text(x + 0.62, cy, col, fontsize=9.5, va="center", ha="left",
                family=FONT, color="#212121",
                fontweight="bold" if key == "PK" else "normal", zorder=4)
        ax.text(x + BOX_W - 0.12, cy, typ, fontsize=8.5, va="center",
                ha="right", family=FONT, color="#616161", zorder=4)
    # Header
    ax.add_patch(Rectangle((x, top - HEADER_H), BOX_W, HEADER_H,
                           facecolor=HEADER_COLOR, edgecolor="none", zorder=3))
    ax.text(x + BOX_W / 2, top - HEADER_H / 2, name, fontsize=12,
            fontweight="bold", color="white", ha="center", va="center",
            family=FONT, zorder=4)
    # Border
    ax.add_patch(Rectangle((x, top - h), BOX_W, h, facecolor="none",
                           edgecolor=BORDER_COLOR, linewidth=1.6, zorder=5))


def _seg(ax, p, q):
    ax.plot([p[0], q[0]], [p[1], q[1]], color=LINE_COLOR, lw=1.6,
            solid_capstyle="butt", zorder=6)


def end_one(ax, p, d):
    """Mandatory 'one' end: two bars near point p; d = unit vector away from the box."""
    nx, ny = -d[1], d[0]
    for off in (0.18, 0.30):
        c = (p[0] + d[0] * off, p[1] + d[1] * off)
        _seg(ax, (c[0] - nx * 0.16, c[1] - ny * 0.16),
             (c[0] + nx * 0.16, c[1] + ny * 0.16))


def end_many(ax, p, d):
    """'Zero-or-many' end: crow's foot touching the box at p plus a circle behind it."""
    nx, ny = -d[1], d[0]
    apex = (p[0] + d[0] * 0.36, p[1] + d[1] * 0.36)
    for s in (-1, 0, 1):
        _seg(ax, apex, (p[0] + nx * 0.18 * s, p[1] + ny * 0.18 * s))
    c = (p[0] + d[0] * 0.52, p[1] + d[1] * 0.52)
    ax.add_patch(Circle(c, 0.13, facecolor="white", edgecolor=LINE_COLOR,
                        linewidth=1.6, zorder=7))


def relation(ax, p_one, d_one, p_many, d_many, label, label_pos, rot=0):
    """Draw a straight relationship line from the parent (one) to the child (many)."""
    _seg(ax, p_one, p_many)
    end_one(ax, p_one, d_one)
    end_many(ax, p_many, d_many)
    ax.text(label_pos[0], label_pos[1], label, fontsize=8.5, color="#37474F",
            ha="center", va="center", family=FONT, rotation=rot,
            style="italic", zorder=7,
            bbox=dict(facecolor="white", edgecolor="none", pad=1.5))


def right(name):
    return TABLES[name][0] + BOX_W


def left(name):
    return TABLES[name][0]


def main():
    fig = plt.figure(figsize=(16, 9), dpi=300)
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 16)
    ax.set_ylim(0, 9)
    ax.axis("off")
    fig.patch.set_facecolor("white")

    ax.text(8, 8.62, "NovaStore – NovaStoreDB Entity Relationship Diagram",
            fontsize=18, fontweight="bold", ha="center", va="center",
            family=FONT, color="#1B2A38")
    ax.text(8, 8.2, "Manually created ERD (Crow's Foot notation) – generated "
            "from the schema script, not an SSMS screenshot",
            fontsize=10, ha="center", va="center", family=FONT,
            color="#607D8B", style="italic")

    for name in TABLES:
        draw_table(ax, name)

    # Top row horizontal lines (y within both boxes, at second-row level)
    y_top = 7.6 - HEADER_H - ROW_H * 1.5
    relation(ax, (right("Customers"), y_top), (1, 0),
             (left("Orders"), y_top), (-1, 0),
             "FK_Orders_Customers", ((right("Customers") + left("Orders")) / 2, y_top + 0.25))
    relation(ax, (right("Orders"), y_top), (1, 0),
             (left("OrderDetails"), y_top), (-1, 0),
             "FK_OrderDetails_Orders", ((right("Orders") + left("OrderDetails")) / 2, y_top + 0.25))

    # Products (bottom) -> OrderDetails (top): vertical line
    xv = TABLES["Products"][0] + BOX_W / 2
    od_bottom = 7.6 - box_height("OrderDetails")
    relation(ax, (xv, 3.9), (0, 1), (xv, od_bottom), (0, -1),
             "FK_OrderDetails_Products", (xv + 1.25, (3.9 + od_bottom) / 2))

    # Categories -> Products: horizontal line in the bottom row
    y_bot = 3.9 - HEADER_H - ROW_H * 1.5
    relation(ax, (right("Categories"), y_bot), (1, 0),
             (left("Products"), y_bot), (-1, 0),
             "FK_Products_Categories", ((right("Categories") + left("Products")) / 2, y_bot + 0.25))

    # Legend
    lx, ly = 0.6, 3.9
    ax.text(lx, ly, "Legend", fontsize=10.5, fontweight="bold", family=FONT, color="#1B2A38", va="top")
    entries = [("PK", "Primary key"), ("FK", "Foreign key"), ("UQ", "Unique constraint")]
    for i, (k, t) in enumerate(entries):
        yy = ly - 0.45 - i * 0.35
        ax.text(lx, yy, k, fontsize=8.5, fontweight="bold", color=MARKER_COLORS[k], family=FONT, va="center")
        ax.text(lx + 0.5, yy, t, fontsize=9, family=FONT, va="center", color="#212121")
    yy = ly - 0.45 - 3 * 0.35 - 0.1
    end_one(ax, (lx, yy), (1, 0)); _seg(ax, (lx, yy), (lx + 0.8, yy))
    ax.text(lx + 1.0, yy, "Exactly one (parent)", fontsize=9, family=FONT, va="center")
    yy -= 0.5
    _seg(ax, (lx, yy), (lx + 0.9, yy)); end_many(ax, (lx + 0.9, yy), (-1, 0))
    ax.text(lx + 1.1, yy, "Zero or many (child)", fontsize=9, family=FONT, va="center")
    ax.text(lx, yy - 0.5, "OrderDetails resolves the\nOrders ↔ Products many-to-many.",
            fontsize=8.5, family=FONT, va="top", color="#607D8B")

    os.makedirs(os.path.dirname(OUT_MAIN), exist_ok=True)
    os.makedirs(os.path.dirname(OUT_COPY), exist_ok=True)
    fig.savefig(OUT_MAIN, dpi=300, facecolor="white")
    shutil.copyfile(OUT_MAIN, OUT_COPY)
    print("Saved", OUT_MAIN, "and", OUT_COPY)


if __name__ == "__main__":
    main()
