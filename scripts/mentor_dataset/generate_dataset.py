#!/usr/bin/env python3
"""
Generate a synthetic mentorchat dataset (JSONL) for TakaMate.

Each row: {
  "intent": str,
  "language": "bn" | "banglish" | "en",
  "context": { ... financial snapshot the assistant may use ... },
  "user": str,
  "assistant": str,
  "suggestions": [str],
  "entities": {"amount": int, "category": str, "period_days": int, ...}
}

Reply numbers are always computed FROM the generated context (grounded),
so the dataset teaches "use the numbers given, never invent".
Generate large counts synthetically:
  python generate_dataset.py --count 800000 --out mentor_800k.jsonl
Preview small:
  python generate_dataset.py --count 2000 --out sample_2000.jsonl
"""
import argparse
import json
import math
import random
from collections import Counter

ITEMS = {
    "Food": ["lunch", "nasta", "snacks", "dinner", "breakfast"],
    "Transport": ["rickshaw", "bus fare", "cng", "ride"],
    "Shopping": ["shopping", "dress", "shirt"],
    "Bills": ["recharge", "internet bill", "gas bill"],
}
CATS = list(ITEMS.keys())


def make_ctx(rng):
    salary = rng.choice([10000, 15000, 20000, 25000, 30000, 40000, 50000])
    fixed = rng.randint(2000, max(3000, salary // 3))
    savings = rng.randint(1000, max(2000, salary // 3))
    if fixed + savings >= salary:
        savings = max(500, salary - fixed - 1000)
    variable = salary - fixed - savings
    day = rng.randint(1, 28)
    dim = 30
    spent_before = rng.randint(0, max(0, variable * (day - 1) // 28)) if day > 1 else 0

    n_items = rng.randint(0, 4)
    today_items = []
    for _ in range(n_items):
        cat = rng.choice(CATS)
        today_items.append({
            "title": rng.choice(ITEMS[cat]),
            "category": cat,
            "amount": rng.choice([20, 30, 40, 50, 60, 80, 100, 120, 150, 200, 250, 300]),
        })
    spent_today = sum(i["amount"] for i in today_items)

    days_left = dim - day + 1
    base_limit = math.ceil(max(0, variable - spent_before) / days_left)
    overspent = max(0, spent_today - base_limit)
    tomorrow_target = max(0, base_limit - overspent)

    totals = {}
    for c in CATS:
        if rng.random() < 0.75:
            totals[c] = rng.randint(100, 4000)
    if not totals:
        totals[rng.choice(CATS)] = rng.randint(100, 2000)

    last7 = {c: rng.randint(0, 1500) for c in CATS if rng.random() < 0.8}
    lent = rng.choice([0, 0, 0, 1000, 2000, 5000])
    borrowed = rng.choice([0, 0, 0, 2000, 5000, 10000])
    overdue = []
    if lent > 0 and rng.random() < 0.3:
        overdue.append(f"Rahim ৳{lent}")

    return {
        "profile_set": True,
        "monthly_salary": salary,
        "fixed_expenses": fixed,
        "savings_goal": savings,
        "variable_budget": variable,
        "day_of_month": day,
        "days_in_month": dim,
        "spent_before_today": spent_before,
        "today": {
            "base_limit": base_limit,
            "spent": spent_today,
            "overspent": overspent,
            "tomorrow_recover_target": tomorrow_target,
        },
        "today_items": today_items,
        "category_totals_this_month": totals,
        "last7_by_category": last7,
        "month_total": sum(totals.values()),
        "yesterday_total": rng.choice([0, 50, 120, 200, 300, 450]),
        "lent_total": lent,
        "borrowed_total": borrowed,
        "overdue_debts": overdue,
        "prepaid_label": None,
    }


def pick(lang, bn, bl, en):
    return {"bn": bn, "banglish": bl, "en": en}[lang]


USER_TEMPLATES = {
    "greeting": {
        "bn": ["আসসালামু আলাইকুম", "হ্যালো", "আসসালামু আলাইকুম, আজ কেমন আছো?"],
        "banglish": ["hello", "assalamu alaikum", "hi, kemon acho?"],
        "en": ["hello", "hi there", "hello, how are you?"],
    },
    "today_limit": {
        "bn": ["আজ কত খরচ করতে পারি?", "আজকে আমার limit কত?", "আজ আর কত খরচ করতে পারবো?"],
        "banglish": ["aj koto khoroch korte pari?", "ajke amar limit koto?", "aj ar koto khoroch korte parbo?"],
        "en": ["how much can I spend today?", "what is today's limit?", "how much is left today?"],
    },
    "plan": {
        "bn": ["প্ল্যান দেখাও", "কালকের plan কী?", "adjust করার plan দাও"],
        "banglish": ["plan dekhao", "kalker plan ki?", "adjust korar plan dao"],
        "en": ["show me the plan", "what's tomorrow's plan?", "how do I recover?"],
    },
    "savings": {
        "bn": ["সেভিংস গোল কত?", "আমার savings কেমন চলছে?", "কত টাকা জমা করতে হবে?"],
        "banglish": ["savings goal koto?", "amar savings kemon cholche?", "koto taka joma korte hobe?"],
        "en": ["what's my savings goal?", "how is my saving going?", "how much should I save?"],
    },
    "today_list": {
        "bn": ["আজকের খরচ দেখাও", "আজ কী কী খরচ করেছি?", "আজকের list দাও"],
        "banglish": ["ajker khoroch dekhao", "aj ki ki khoroch korechi?", "ajker list dao"],
        "en": ["show today's expenses", "what did I spend today?", "list today's spending"],
    },
    "category": {
        "bn": ["কোন খাতে বেশি খরচ হয়েছে?", "সবচেয়ে বেশি খরচ কীসে?", "category অনুযায়ী দেখাও"],
        "banglish": ["kon khate beshi khoroch hoyeche?", "sobcheye beshi khoroch kishe?", "category onujayi dekhao"],
        "en": ["which category did I spend most on?", "biggest spending category?", "show by category"],
    },
    "allocation": {
        "bn": ["আজ কোন খাতে খরচ করা উচিত?", "কী কী খাতে খরচ করবো আজ?", "আজ কোথায় খরচ করা উচিত?"],
        "banglish": ["aj kon khate khoroch kora uchit?", "ki ki khate khoroch korbo aj?", "aj kothay khoroch kora uchit?"],
        "en": ["which categories should I spend on today?", "where should I spend today?"],
    },
    "month_total": {
        "bn": ["এই মাসে মোট কত খরচ?", "মাসের মোট খরচ কত?", "এই মাসে সব মিলিয়ে কত গেছে?"],
        "banglish": ["ei mashe mot koto khoroch?", "masher mot khoroch koto?", "ei mashe sob miliye koto geche?"],
        "en": ["how much have I spent this month?", "monthly total spending?"],
    },
    "yesterday": {
        "bn": ["গতকাল কত খরচ করেছি?", "কালকে কত গেছে?", "গতকালের হিসাব দাও"],
        "banglish": ["gotokal koto khoroch korechi?", "kalke koto geche?", "gotokal er hisab dao"],
        "en": ["how much did I spend yesterday?", "yesterday's spending?"],
    },
    "debt_query": {
        "bn": ["কার কাছে কত বাকি আছে?", "আমার debt কত?", "কত টাকা বাকি আছে?"],
        "banglish": ["kar kache koto baki ache?", "amar debt koto?", "koto taka baki ache?"],
        "en": ["how much is owed to me?", "what are my debts?", "outstanding balance?"],
    },
    "salary_info": {
        "bn": ["আমার বেতন কত?", "monthly income কত?", "আমার আয় কত?"],
        "banglish": ["amar beton koto?", "monthly income koto?", "amar ay koto?"],
        "en": ["what's my salary?", "my monthly income?"],
    },
    "reduce_tip": {
        "bn": ["খরচ কমানোর উপায় কী?", "কীভাবে খরচ কমাবো?", "সবচেয়ে বড় খাত কেন বেশি?"],
        "banglish": ["khoroch komanor upay ki?", "kivabe khoroch komabo?", "sobcheye boro khat ken beshi?"],
        "en": ["how can I cut spending?", "why is my biggest category so high?", "reduce expenses tips?"],
    },
    "thanks": {
        "bn": ["ধন্যবাদ", "শুকরিয়া", "অনেক ধন্যবাদ"],
        "banglish": ["dhonnobad", "thanks", "onek dhonnobad"],
        "en": ["thanks", "thank you", "thank you so much"],
    },
    "help": {
        "bn": ["কী কী পারো?", "তুমি কী কী করতে পারো?", "help করো"],
        "banglish": ["ki ki paren?", "tumi ki ki korte paro?", "help koro"],
        "en": ["what can you do?", "help me", "show options"],
    },
}

ADD_TEMPLATES = {
    "bn": ["আজ {amount} টাকা {title} add করো", "{amount} টাকা {title} খরচ যোগ করো", "আমি {amount} টাকার {title} কিনলাম, add করো"],
    "banglish": ["{amount} tk {title} add koro", "aj {amount} taka {title} khoroch add koro", "{amount} tk diye {title} kinlam, add koro"],
    "en": ["add {amount} taka for {title}", "{amount} tk {title} expense, please add", "I spent {amount} on {title}, add it"],
}

SUGGESTIONS = {
    "today_limit": {
        "bn": ["সেভিংস গোল কত?", "আজকের খরচ দেখাও"],
        "banglish": ["Savings goal koto?", "Ajker khoroch dekhao"],
        "en": ["What's my savings goal?", "Show today's expenses"],
    },
    "plan": {
        "bn": ["কোন খাতে বেশি খরচ হয়েছে?", "আজকের খরচ দেখাও"],
        "banglish": ["Kon khate beshi khoroch hoyeche?", "Ajker khoroch dekhao"],
        "en": ["Which category is highest?", "Show today's expenses"],
    },
}


def reply_for(intent, lang, ctx, ent):
    t = ctx["today"]
    top_cat = max(ctx["category_totals_this_month"].items(), key=lambda kv: kv[1])[0] if ctx["category_totals_this_month"] else None

    if intent == "greeting":
        return pick(lang,
            f"আসসালামু আলাইকুম! আজ আপনার limit ৳{t['base_limit']}, খরচ ৳{t['spent']}। কী জানতে চান?",
            f"Assalamu alaikum! Aj apnar limit ৳{t['base_limit']}, khoroch ৳{t['spent']}. Ki jante chan?",
            f"Hello! Today's limit is ৳{t['base_limit']}, spent ৳{t['spent']}. How can I help?")
    if intent == "today_limit":
        if t["overspent"] > 0:
            return pick(lang,
                f"আজ limit ছিল ৳{t['base_limit']}, খরচ ৳{t['spent']} — ৳{t['overspent']} বেশি। কাল ৳{t['tomorrow_recover_target']} রাখলেই adjust হবে।",
                f"Aj limit chilo ৳{t['base_limit']}, khoroch ৳{t['spent']} — ৳{t['overspent']} beshi. Kal ৳{t['tomorrow_recover_target']} rakhlei adjust hobe.",
                f"Limit was ৳{t['base_limit']}, you spent ৳{t['spent']} — ৳{t['overspent']} over. Keep tomorrow at ৳{t['tomorrow_recover_target']} to recover.")
        rem = t["base_limit"] - t["spent"]
        return pick(lang,
            f"আজ আপনার limit ৳{t['base_limit']}। খরচ ৳{t['spent']}, বাকি ৳{rem}।",
            f"Aj apnar limit ৳{t['base_limit']}. Khoroch ৳{t['spent']}, baki ৳{rem}.",
            f"Today's limit is ৳{t['base_limit']}. Spent ৳{t['spent']}, remaining ৳{rem}.")
    if intent == "plan":
        if t["overspent"] > 0:
            return pick(lang,
                f"Plan A: কাল ৳{t['tomorrow_recover_target']} রাখুন — বাড়তি ৳{t['overspent']} adjust হবে।",
                f"Plan A: Kal ৳{t['tomorrow_recover_target']} rakhun — beshi ৳{t['overspent']} adjust hobe.",
                f"Plan A: keep tomorrow at ৳{t['tomorrow_recover_target']} to recover the ৳{t['overspent']} overspend.")
        return pick(lang,
            "আপনি on-track-এ আছেন, আলাদা plan দরকার নেই।",
            "Apni on-track e achen, alada plan dorkar nai.",
            "You are on track, no recovery plan needed.")
    if intent == "savings":
        return pick(lang,
            f"আপনার monthly savings goal ৳{ctx['savings_goal']}। Variable budget ৳{ctx['variable_budget']}।",
            f"Apnar monthly savings goal ৳{ctx['savings_goal']}. Variable budget ৳{ctx['variable_budget']}.",
            f"Your monthly savings goal is ৳{ctx['savings_goal']}. Variable budget is ৳{ctx['variable_budget']}.")
    if intent == "today_list":
        if not ctx["today_items"]:
            return pick(lang, "আজ এখনও কোনো খরচ যোগ হয়নি।", "Aj ekhono kono khoroch jog hoy nai.", "No expenses added today yet.")
        lst = " • ".join(f"{i['title']} ৳{i['amount']}" for i in ctx["today_items"])
        return pick(lang, f"আজকের খরচ (মোট ৳{t['spent']}): {lst}", f"Ajker khoroch (mot ৳{t['spent']}): {lst}", f"Today's expenses (total ৳{t['spent']}): {lst}")
    if intent == "category":
        items = sorted(ctx["category_totals_this_month"].items(), key=lambda kv: -kv[1])[:3]
        lines = ", ".join(f"{k} ৳{v}" for k, v in items)
        return pick(lang,
            f"এই মাসে সবচেয়ে বেশি খরচ: {lines}।",
            f"Ei mashe sobcheye beshi khoroch: {lines}.",
            f"Biggest spending this month: {lines}.")
    if intent == "allocation":
        rem = max(0, t["base_limit"] - t["spent"])
        parts = []
        for cat, total in sorted(ctx["last7_by_category"].items(), key=lambda kv: -kv[1])[:3]:
            avg = round(total / 7)
            parts.append(f"{cat} ৳{min(avg, rem)}")
        return pick(lang,
            f"আজ হাতে আছে ৳{rem}। Last 7 days অনুযায়ী: {', '.join(parts)}।",
            f"Aj hate ache ৳{rem}. Last 7 days onujayi: {', '.join(parts)}.",
            f"You have ৳{rem} left today. Based on last 7 days: {', '.join(parts)}.")
    if intent == "month_total":
        return pick(lang,
            f"এই মাসে মোট খরচ ৳{ctx['month_total']}।{f' সবচেয়ে বেশি {top_cat} খাতে।' if top_cat else ''}",
            f"Ei mashe mot khoroch ৳{ctx['month_total']}.{f' Sobcheye beshi {top_cat} khate.' if top_cat else ''}",
            f"Total spending this month is ৳{ctx['month_total']}.{f' Highest is {top_cat}.' if top_cat else ''}")
    if intent == "yesterday":
        return pick(lang,
            f"গতকাল মোট খরচ ছিল ৳{ctx['yesterday_total']}।" if ctx["yesterday_total"] else "গতকাল কোনো খরচ যোগ হয়নি।",
            f"Gotokal mot khoroch chilo ৳{ctx['yesterday_total']}।".replace("।", ".") if ctx["yesterday_total"] else "Gotokal kono khoroch jog hoy nai.",
            f"Yesterday you spent ৳{ctx['yesterday_total']}." if ctx["yesterday_total"] else "No expenses were added yesterday.")
    if intent == "debt_query":
        return pick(lang,
            f"আপনার কাছে বাকি (lent): ৳{ctx['lent_total']}। আপনার debt (borrowed): ৳{ctx['borrowed_total']}।",
            f"Apnar kache baki (lent): ৳{ctx['lent_total']}. Apnar debt (borrowed): ৳{ctx['borrowed_total']}.",
            f"Lent to others: ৳{ctx['lent_total']}. You owe: ৳{ctx['borrowed_total']}.")
    if intent == "salary_info":
        return pick(lang,
            f"আপনার monthly income ৳{ctx['monthly_salary']}। Fixed ৳{ctx['fixed_expenses']}, savings goal ৳{ctx['savings_goal']}।",
            f"Apnar monthly income ৳{ctx['monthly_salary']}. Fixed ৳{ctx['fixed_expenses']}, savings goal ৳{ctx['savings_goal']}.",
            f"Your monthly income is ৳{ctx['monthly_salary']}. Fixed ৳{ctx['fixed_expenses']}, savings goal ৳{ctx['savings_goal']}.")
    if intent == "reduce_tip":
        return pick(lang,
            f"{top_cat or 'সবচেয়ে বড় খাত'} খাতে: কেনার আগে ভাবুন, সন্ধ্যায় ছোট খরচগুলো check করুন, কালকের target ৳{t['tomorrow_recover_target']} মানুন।",
            f"{top_cat or 'sobcheye boro khat'} khate: kenar age vabun, sondhyay choto khoroch check korun, kaler target ৳{t['tomorrow_recover_target']} manun.",
            f"For {top_cat or 'your biggest category'}: pause before buying, review small spends in the evening, and stick to tomorrow's ৳{t['tomorrow_recover_target']} target.")
    if intent == "add_expense":
        period = ent.get("period_days", 1)
        suffix = pick(lang, f" ({period} দিনের জন্য)", f" ({period} diner jonno)", f" (for {period} days)") if period > 1 else ""
        return pick(lang,
            f"যোগ হয়েছে: {ent['title']} — ৳{ent['amount']} ({ent['category']}){suffix}।",
            f"Jog hoyeche: {ent['title']} — ৳{ent['amount']} ({ent['category']}){suffix}.",
            f"Added: {ent['title']} — ৳{ent['amount']} ({ent['category']}){suffix}.")
    if intent == "thanks":
        return pick(lang, "স্বাগতম! আর কিছু লাগলে বলুন।", "Sagotom! Ar kichu lagle bolun.", "You're welcome! Anything else?")
    if intent == "help":
        return pick(lang,
            "আমি পারবো: আজকের limit, plan, savings, category, এই মাস/গতকালের হিসাব, বাকি, আর খরচ যোগ করা।",
            "Ami parbo: ajker limit, plan, savings, category, ei mas/gotokaler hisab, baki, ar khoroch jog kora.",
            "I can help with today's limit, plans, savings, categories, monthly/yesterday totals, debts, and adding expenses.")
    return pick(lang, "বাজেট নিয়ে জিজ্ঞেস করুন।", "Budget niye jigges korun.", "Ask me about your budget.")


INTENT_WEIGHTS = [
    ("greeting", 4), ("today_limit", 14), ("plan", 10), ("savings", 8),
    ("today_list", 10), ("category", 10), ("allocation", 8), ("month_total", 8),
    ("yesterday", 6), ("debt_query", 6), ("salary_info", 5), ("reduce_tip", 7),
    ("add_expense", 14), ("thanks", 3), ("help", 3),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=2000)
    ap.add_argument("--out", default="sample_2000.jsonl")
    ap.add_argument("--seed", type=int, default=42)
    args = ap.parse_args()

    rng = random.Random(args.seed)
    intents = [i for i, _ in INTENT_WEIGHTS]
    weights = [w for _, w in INTENT_WEIGHTS]
    seen = set()
    counts = Counter()

    with open(args.out, "w", encoding="utf-8") as fh:
        written = 0
        attempts = 0
        while written < args.count and attempts < args.count * 20:
            attempts += 1
            intent = rng.choices(intents, weights=weights)[0]
            lang = rng.choice(["bn", "banglish", "en"])
            ctx = make_ctx(rng)
            ent = {}

            if intent == "add_expense":
                category = rng.choice(CATS)
                title = rng.choice(ITEMS[category])
                amount = rng.choice([20, 30, 40, 50, 60, 80, 100, 120, 150, 200, 250, 300, 400, 500, 600, 800, 1000])
                period = rng.choice([1, 1, 1, 3, 7]) if category == "Food" else 1
                ent = {"title": title, "category": category, "amount": amount, "period_days": period}
                tmpl = rng.choice(ADD_TEMPLATES[lang])
                if period > 1 and lang == "banglish":
                    user = f"aj {amount} tk {period} diner {title} add koro"
                elif period > 1 and lang == "bn":
                    user = f"আজ {amount} টাকা {period} দিনের {title} add করো"
                elif period > 1:
                    user = f"add {amount} taka for {title} for {period} days"
                else:
                    user = tmpl.format(amount=amount, title=title)
            else:
                user = rng.choice(USER_TEMPLATES[intent][lang])

            key = (intent, user, ctx["today"]["spent"], ctx["today"]["base_limit"])
            if key in seen:
                continue
            seen.add(key)

            row = {
                "intent": intent,
                "language": lang,
                "context": ctx,
                "user": user,
                "assistant": reply_for(intent, lang, ctx, ent),
                "suggestions": SUGGESTIONS.get(intent, {}).get(
                    lang, ["আজ কত খরচ করতে পারি?"] if lang == "bn" else ["Aj koto khoroch korte pari?"]
                ),
                "entities": ent,
            }
            fh.write(json.dumps(row, ensure_ascii=False) + "\n")
            counts[intent] += 1
            written += 1

    print(f"Wrote {written} rows to {args.out}")
    print("Per-intent counts:")
    for k, v in counts.most_common():
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
