# Phase 1 manual test checklist

Run on an Android phone against the local API. Tick each box as it passes; note the case number for anything that fails.

**Setup**
1. `cd backend && npm run dev`
2. Phone on USB: `adb reverse tcp:3000 tcp:3000`
3. `cd mobile && flutter run --flavor dev`

Do every case in English first. Repeat the cases marked **(UR)** in Urdu: everything should read right to left and nothing should be clipped.

Tester: ____________  Date: ____________  Phone / Android version: ____________  Build: ____________

## A. Start, sign-in, language
- [ ] **1.** Fresh install: pick a language and sign in with an email code. You land on Home with "No entries yet" and one "Add account" button. **(UR)**
- [ ] **2.** Switch the language from the Home menu. Every screen changes language and direction.
- [ ] **3.** Turn on App lock, close the app and reopen it. The lock screen shows first.

## B. Accounts
- [ ] **4.** Add a Cash account with a balance now of Rs 1,500. The list and the total both show Rs 1,500. **(UR)**
- [ ] **5.** Add a JazzCash, Easypaisa, NayaPay, SadaPay, Bank ("HBL", last 4 "1234"), Card and Gullak account. Each shows the right icon. The Gullak shows a clay pot, never a pig.
- [ ] **6.** Enter last 4 digits "12a4" or "123". You see "Enter exactly 4 digits".
- [ ] **7.** Give a card account a negative balance. It shows in red and the total goes down.
- [ ] **8.** Edit an account's name. After adding an entry to it, the starting balance and currency can no longer be changed.

## C. Quick add and the full form
- [ ] **9.** Home, Add entry, type 1 5 0, Save. You see "Expense saved", the cash balance drops by Rs 150, and it took 2 taps besides the digits.
- [ ] **10.** Save stays greyed out until the amount is above 0. 00, the decimal point and backspace work. You can't type more than 2 paisa digits.
- [ ] **11.** Open quick add again. The account and category from your last expense are already chosen.
- [ ] **12.** Undo after saving removes the entry and puts the balance back.
- [ ] **13.** Switch to Income, enter 5,000 and save. The balance goes up.
- [ ] **14.** Type each of these lines in the quick add text field:
  - [ ] "chai 150" gives Rs 150, Eating out
  - [ ] "grocery 4200 jazzcash" gives Food & groceries, JazzCash, and picks your JazzCash account
  - [ ] "eidi Ali 1000" switches to Income with Ali as who gave
  - [ ] "petrol 2k card" gives Rs 2,000, card
  - [ ] "بجلی ۳۵۰۰" gives Rs 3,500, Utilities **(UR)**
- [ ] **15.** Tap More details: the amount you typed is kept. Choose Charity: the purpose switches to Given. Add a note, who or where, and tags "eid, family".
- [ ] **16.** Under payment method, choose "Other, type a name", enter "Meezan app" and save. Next time, "Meezan app" is in the method list.
- [ ] **17.** Transfer Rs 5,000 from Bank to Cash. Both balances change, the total doesn't, and this month's money in and out don't change.
- [ ] **18.** Try a transfer with only one account. You're told to add a second account.

## D. Favourites and "Same as yesterday"
- [ ] **19.** Add "Chai" Rs 150 twice. Quick add shows "Your usual: Chai Rs 150", and one tap saves it.
- [ ] **20.** With entries dated yesterday, "Same as yesterday" shows them all ticked. Untick one and add: only the ticked ones are copied to today, and a single Undo removes them all.

## E. Activity, search, edit, delete
- [ ] **21.** Activity groups entries under Today / Yesterday / a date, with − and + amounts. Transfers read "A to B". **(UR)**
- [ ] **22.** Open an entry, change the amount, add tags and save. You see "Changes saved" and the balance updates.
- [ ] **23.** Delete an entry from its edit screen, then tap Undo. It comes back.
- [ ] **24.** Search finds a note ("ali"), a who or where, a tag, and a category name in the current language ("Rent" / "کرایہ"). **(UR)**
- [ ] **25.** In Filters, tick Expense and set the amount to at least 1,000. The button shows "Filters, 2 on". Clear filters resets them.

## F. Balance checks
- [ ] **26.** Edit an account, tap Check balance and enter a lower real amount. You see "Balance adjusted by −Rs …", and Activity shows a "Balance adjustment" entry.
- [ ] **27.** Check again with the same amount. You see "Balance confirmed" and no new entry is added.
- [ ] **28.** Move the phone's date more than 7 days past the last check (or the account's creation). Accounts asks "Is this still right?". Both "Yes, it's right" and "No, fix it" work.

## G. Budgets
- [ ] **29.** Set a monthly total of Rs 10,000 and Food & groceries Rs 1,000. The cards show "Rs 0 of …".
- [ ] **30.** Spend Rs 850 on food: "85% used, Rs 150 left" with a warning icon. Spend more: "Over by …" in red.
- [ ] **31.** Saving an expense that takes a budget to 80% or more adds a second line to the saved message, e.g. "Food & groceries: 90% of this month's budget used".
- [ ] **32.** An expense marked Saved does not count toward the monthly total.
- [ ] **33.** Removing a budget works. A budget repeats next month (move the phone's date to check).

## H. Home and Insights
- [ ] **34.** Home shows the total, this month's money in and out, the budget bar, how many categories are near or over budget, and the 5 latest entries. Tapping the total opens Accounts; "See all" opens Activity. **(UR)**
- [ ] **35.** Insights for this month shows spent / saved / given with percentages, money in and out bars, categories, top places (by amount and by how often) and payment methods.
- [ ] **36.** Tap a category in Insights. Activity opens filtered to that category and month.
- [ ] **37.** Week, Quarter and Year work. Previous works. Next is greyed out for the current period.
- [ ] **38.** Charts are easy to read in dark mode.

## I. Reminder, shortcuts, widget, tile
- [ ] **39.** Evening reminder: turn it on, allow notifications, and set the time a couple of minutes ahead. "Any cash spending today?" arrives, and tapping it opens quick add. **(UR: the text is in Urdu)**
- [ ] **40.** Refuse notification permission. The reminder stays off and the screen explains why.
- [ ] **41.** Restart the phone. The reminder still arrives.
- [ ] **42.** Long-press the app icon. "Add cash expense" opens quick add on Expense; "Add Eidi" opens it on Income.
- [ ] **43.** Add the Home Ledger widget to the home screen. It shows "Add entry" and no amounts. Tapping it opens quick add, behind the lock screen if App lock is on.
- [ ] **44.** Add the "Add entry" Quick Settings tile. Tapping it closes the shade and opens quick add.

## J. Export and backup
- [ ] **45.** Export this month. The share sheet opens with a CSV. Opened in Excel or Google Sheets, Urdu names display correctly and amounts look like 150.00.
- [ ] **46.** Export "Last month" with no entries. You see "No entries in this period".
- [ ] **47.** Back up now and save the file to Drive or Files.
- [ ] **48.** Uninstall, reinstall, sign in with the same account and restore the file. Everything is back and the balances match.
- [ ] **49.** Restore a file that isn't a backup. You see "That file isn't a Home Ledger backup."
- [ ] **50.** Restore a backup from a different account. It is refused.

## K. Offline, accessibility, speed
- [ ] **51.** Turn on airplane mode. Everything in sections B–J works (sign-in needs the network).
- [ ] **52.** At the largest font size nothing overflows. With TalkBack on, every button and row is read sensibly. **(UR)**
- [ ] **53.** Time yourself adding a cash expense from Home. It takes under 5 seconds.

## Failures

| Case | What happened | Language | Screenshot / notes |
| --- | --- | --- | --- |
| | | | |
