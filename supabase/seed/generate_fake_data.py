"""Generate supabase/seed/fake_data.sql: FAKE demo data for the development project.

No real people. Names are picked at random from common first names and
made-up family names; mobile numbers are made up. Every row's id starts
with "de0000" so fake_data_remove.sql can find it again.

Run:  python supabase/seed/generate_fake_data.py
The fixed random seed gives the same file every time.
"""
import random
from pathlib import Path

random.seed(2026)
OUT = Path(__file__).with_name("fake_data.sql")

# id prefixes (hex): de000001 branches, ...02 classes, ...03 children,
# ...04 guardians, ...05 staff, ...06 auth users of guardians who joined
def uid(kind: int, n: int) -> str:
    return f"de{kind:06x}-0000-4000-8000-{n:012x}"

BRANCHES = [("Zahra", "الزهراء"), ("Mesayel", "المسايل"), ("Qortuba", "قرطبة"), ("Qurain", "القرين")]
LEVELS = [("minitos", "Minitos"), ("toddlers", "Toddlers"), ("prek", "PreK"), ("kg1", "KG1"), ("kg2", "KG2")]
# extra "B" classes at the two bigger branches
EXTRA = {"Zahra": ["kg1", "kg2"], "Mesayel": ["prek", "kg1", "kg2"]}
YEAR = "2026-2027"

BOYS = [("Yousef", "يوسف"), ("Omar", "عمر"), ("Ali", "علي"), ("Hamad", "حمد"), ("Salem", "سالم"),
        ("Fahad", "فهد"), ("Khaled", "خالد"), ("Abdullah", "عبدالله"), ("Mohammad", "محمد"),
        ("Saud", "سعود"), ("Nasser", "ناصر"), ("Bader", "بدر"), ("Talal", "طلال"), ("Hamza", "حمزة"),
        ("Zaid", "زيد"), ("Adam", "آدم"), ("Rayan", "ريان"), ("Mishari", "مشاري")]
GIRLS = [("Noor", "نور"), ("Sara", "سارة"), ("Fatma", "فاطمة"), ("Maryam", "مريم"), ("Lulwa", "لولوة"),
         ("Dana", "دانة"), ("Hessa", "حصة"), ("Jana", "جنى"), ("Layan", "ليان"), ("Ghala", "غلا"),
         ("Reem", "ريم"), ("Shahad", "شهد"), ("Joud", "جود"), ("Aisha", "عائشة"), ("Yasmin", "ياسمين"),
         ("Lana", "لانا"), ("Haya", "هيا"), ("Farah", "فرح")]
# made-up family names (Demo + a plain word), so nobody is mistaken for a real family
FAMILIES = [("Demo-Najmi", "النجمي التجريبي"), ("Demo-Bahri", "البحري التجريبي"), ("Demo-Qamari", "القمري التجريبي"),
            ("Demo-Wardi", "الوردي التجريبي"), ("Demo-Sahabi", "السحابي التجريبي"), ("Demo-Ramli", "الرملي التجريبي"),
            ("Demo-Nakhli", "النخلي التجريبي"), ("Demo-Jabali", "الجبلي التجريبي"), ("Demo-Nahri", "النهري التجريبي"),
            ("Demo-Shamsi", "الشمسي التجريبي"), ("Demo-Lulu", "اللؤلؤي التجريبي"), ("Demo-Fajri", "الفجري التجريبي"),
            ("Demo-Ghaimi", "الغيمي التجريبي"), ("Demo-Zahri", "الزهري التجريبي"), ("Demo-Barqi", "البرقي التجريبي"),
            ("Demo-Saifi", "الصيفي التجريبي"), ("Demo-Rabii", "الربيعي التجريبي"), ("Demo-Thalji", "الثلجي التجريبي")]
ADULT_MEN = ["Ahmad", "Mohammad", "Faisal", "Khaled", "Waleed", "Jassim", "Mansour", "Adel", "Bader", "Hamad"]
ADULT_WOMEN = ["Amal", "Huda", "Mona", "Nadia", "Shaikha", "Asma", "Rana", "Hanan", "Dalal", "Nouf"]
STAFF_FIRST = ["Grace", "Anna", "Maria", "Joy", "Rana", "Hala", "Mira", "Lina", "Sophie", "Nadia",
               "Dina", "Rita", "Carla", "Zeina", "Leila", "Ruth", "Elena", "Rose", "Mai", "Nisha"]

AGE = {"minitos": 1, "toddlers": 2, "prek": 3, "kg1": 4, "kg2": 5}  # age on 1 Sep 2026


def q(v):
    if v is None:
        return "null"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


def row(*vals):
    return "(" + ", ".join(q(v) for v in vals) + ")"


mobile_n = 0
def fake_mobile():
    """Made-up Kuwaiti mobile in E.164. Demo numbers: never send SMS to them."""
    global mobile_n
    mobile_n += 1
    return f"+9659990{mobile_n:04d}"


BAD_MOBILES = ["12345", "+96599", "965 9990 1234", "+965999012345678", "not given", "+1 555 0100"]

branches, classes, children, guardians, links, staff, staff_classes, auth_users = [], [], [], [], [], [], [], []

for bi, (en, ar) in enumerate(BRANCHES, 1):
    branches.append(row(uid(1, bi), en, ar))

class_n = 0
class_list = []  # (class_id, branch_idx, level)
for bi, (bname, _) in enumerate(BRANCHES, 1):
    for level, label in LEVELS:
        sections = ["A"] + (["B"] if level in EXTRA.get(bname, []) else [])
        for sec in sections:
            class_n += 1
            cid = uid(2, class_n)
            classes.append(row(cid, uid(1, bi), level, f"{label}-{sec}", YEAR))
            class_list.append((cid, bi, level))

# ---------- children and families ----------
child_n = guardian_n = joined_n = 0
dq = {"no_guardian": 0, "bad_mobile": 0, "no_class": 0, "no_mobile": 0}


def new_guardian(family, relation):
    """One fake guardian; ~30% have joined the app, a few have bad or missing mobiles."""
    global guardian_n, joined_n
    guardian_n += 1
    gid = uid(4, guardian_n)
    fam_en, fam_ar = family
    if relation == "mother":
        name = f"{random.choice(ADULT_WOMEN)} {fam_en}"
    elif relation == "father":
        name = f"{random.choice(ADULT_MEN)} {fam_en}"
    else:
        name = f"{random.choice(ADULT_WOMEN + ADULT_MEN)} {fam_en}"
    r = random.random()
    if r < 0.05:
        mobile = random.choice(BAD_MOBILES); dq["bad_mobile"] += 1
    elif r < 0.08:
        mobile = None; dq["no_mobile"] += 1
    else:
        mobile = fake_mobile()
    user_id = None
    if mobile and mobile.startswith("+9659990") and len(mobile) == 12 and random.random() < 0.3:
        joined_n += 1
        user_id = uid(6, joined_n)
        auth_users.append(f"('{user_id}')")
    email = f"{name.split()[0].lower()}.{guardian_n}@example.com" if random.random() < 0.4 else None
    lang = random.choice(["ar", "ar", "ar", "en"])
    guardians.append(row(gid, user_id, name, mobile, email, lang))
    return gid


def add_child(class_id, level, family, sibling_guardians):
    global child_n
    child_n += 1
    cid = uid(3, child_n)
    boy = random.random() < 0.5
    first_en, first_ar = random.choice(BOYS if boy else GIRLS)
    fam_en, fam_ar = family
    age = AGE[level] if level else random.choice([3, 4])
    dob = f"{2026 - age - (1 if random.random() < 0.4 else 0)}-{random.randint(1, 12):02d}-{random.randint(1, 28):02d}"
    children.append(row(cid, first_en, fam_en, f"{first_ar} {fam_ar}", dob, class_id))
    if level is None:
        dq["no_class"] += 1
    for gid, relation, primary in sibling_guardians:
        links.append(row(cid, gid, relation, primary, relation != "other"))
    if not sibling_guardians:
        dq["no_guardian"] += 1
    return cid


families = list(FAMILIES)
for class_id, bi, level in class_list:
    for _ in range(random.randint(5, 8)):
        family = random.choice(families)
        roll = random.random()
        if roll < 0.04:
            gl = []  # no guardian: data-quality case
        else:
            n = 1 if roll < 0.25 else (2 if roll < 0.85 else 3)
            relations = ["mother", "father", "other"][:n]
            if n == 1:
                relations = [random.choice(["mother", "father"])]
            gl = [(new_guardian(family, rel), rel, i == 0) for i, rel in enumerate(relations)]
        add_child(class_id, level, family, gl)
        # ~15%: a younger sibling in the same branch, sharing the guardians
        if gl and random.random() < 0.15:
            younger = [c for c in class_list if c[1] == bi and list(AGE).index(c[2]) < list(AGE).index(level)]
            if younger:
                yc = random.choice(younger)
                add_child(yc[0], yc[2], family, gl)

# a few children with no class (data-quality case)
for _ in range(3):
    family = random.choice(families)
    add_child(None, None, family, [(new_guardian(family, "mother"), "mother", True)])

# ---------- staff ----------
staff_n = 0
def add_staff(name, role, branch_idx):
    global staff_n
    staff_n += 1
    sid = uid(5, staff_n)
    branch = uid(1, branch_idx) if branch_idx else None
    email = f"{name.lower().replace(' ', '.').replace('(', '').replace(')', '')}.{staff_n}@example.com"
    staff.append(row(sid, name, role, branch, fake_mobile(), email, True))
    return sid

add_staff("Demo Admin One", "admin", None)
add_staff("Demo Admin Two", "admin", None)
for bi, (bname, _) in enumerate(BRANCHES, 1):
    add_staff(f"{bname} Head (Demo)", "branch_head", bi)
    add_staff(f"{bname} Office (Demo)", "branch_office", bi)
    add_staff(f"{bname} Gate (Demo)", "gate", bi)
    for cid, cbi, level in class_list:
        if cbi != bi:
            continue
        t = add_staff(f"Ms {random.choice(STAFF_FIRST)} (Demo T{staff_n + 1})", "teacher", bi)
        a = add_staff(f"Ms {random.choice(STAFF_FIRST)} (Demo A{staff_n + 1})", "assistant", bi)
        staff_classes.append(row(t, cid, True))
        staff_classes.append(row(a, cid, False))
# one inactive leaver, to test filters
add_staff("Former Teacher (Demo)", "teacher", 2)
staff[-1] = staff[-1][:-len("true)")] + "false)"


def block(title, table, cols, rows):
    return f"-- {title}\ninsert into {table} ({cols}) values\n" + ",\n".join(rows) + ";\n"


header = f"""-- =====================================================================
-- FAKE demo data for the DEVELOPMENT Supabase project only.
-- Generated by supabase/seed/generate_fake_data.py; edit that, not this.
-- No real people: made-up names (family names start with "Demo-"),
-- made-up mobiles (+9659990xxxx: never send SMS to them), example.com emails.
-- Every id starts with "de0000"; supabase/seed/fake_data_remove.sql removes it all.
--
-- Contents: {len(branches)} branches, {len(classes)} classes, {len(children)} children,
-- {len(guardians)} guardians ({joined_n} joined the app), {len(staff)} staff.
-- Data-quality cases: {dq['no_guardian']} children without a guardian, {dq['no_class']} without a class,
-- {dq['bad_mobile']} guardians with a bad mobile, {dq['no_mobile']} with no mobile.
--
-- Run in the Supabase SQL Editor (as postgres). Stops if already loaded.
-- =====================================================================
begin;

do $$ begin
  if exists (select 1 from branches where id::text like 'de000001-%') then
    raise exception 'Demo data is already loaded. Run fake_data_remove.sql first to reload it.';
  end if;
end $$;

"""

sql = header
sql += block("Auth users for the guardians who have joined (no email or phone: they cannot sign in)",
             "auth.users", "id", auth_users)
sql += block("Branches", "branches", "id, name_en, name_ar", branches)
sql += block("Classes", "classes", "id, branch_id, level, name, academic_year", classes)
sql += block("Children", "children", "id, first_name_en, last_name_en, full_name_ar, date_of_birth, class_id", children)
sql += block("Guardians", "guardians", "id, user_id, full_name, mobile_e164, email, preferred_lang", guardians)
sql += block("Child-guardian links", "child_guardians", "child_id, guardian_id, relation, is_primary, can_pickup", links)
sql += block("Staff", "staff", "id, full_name, role, branch_id, mobile_e164, email, active", staff)
sql += block("Class assignments", "staff_classes", "staff_id, class_id, can_approve", staff_classes)
sql += "\ncommit;\n"

OUT.write_text(sql, encoding="utf-8", newline="\n")
print(f"wrote {OUT.name}: {len(branches)} branches, {len(classes)} classes, {len(children)} children, "
      f"{len(guardians)} guardians ({joined_n} joined), {len(staff)} staff; data-quality: {dq}")
