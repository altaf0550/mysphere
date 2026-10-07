import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_theme_extension.dart';
import 'package:mysphere/core/constants/app_icons.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = _faqs;
    final items = all.where((faq) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return faq.question.toLowerCase().contains(q) ||
          faq.searchText.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('FAQs'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(AppIcons.back),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search questions',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                  filled: true,
                  fillColor: context.surfaceElevatedColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: context.inflowColor),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                children: [
                  Text(
                    _query.isEmpty
                        ? '${items.length} questions'
                        : '${items.length} matching questions',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No FAQ found for your search. Try words like salary, EMI, card, SIP, goals, or available.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.textSecondary),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final faq = items[index];
                        return _FaqTile(faq: faq);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.faq});

  final _FaqItem faq;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.borderColor),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          iconColor: context.textSecondary,
          collapsedIconColor: context.textSecondary,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text(
            faq.question,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          trailing: const Icon(Icons.keyboard_arrow_down_rounded, size: 24),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 14),
            _FaqAnswer(answer: faq.answer),
          ],
        ),
      ),
    );
  }
}

class _FaqAnswer extends StatelessWidget {
  const _FaqAnswer({required this.answer});

  final List<_FaqBlock> answer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in answer) ...[
          if (block is _FaqParagraph)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RichText(
                text: TextSpan(
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.textPrimary,
                    height: 1.5,
                  ),
                  children: _inlineSpans(context, block.text),
                ),
              ),
            ),
          if (block is _FaqBulletList)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in block.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: context.inflowColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: context.textPrimary,
                                      height: 1.5,
                                    ),
                                children: _inlineSpans(context, item),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (block is _FaqGuide)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.inflowColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.inflowColor.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: context.inflowColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textPrimary,
                          height: 1.45,
                        ),
                        children: _inlineSpans(context, block.text),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  List<TextSpan> _inlineSpans(BuildContext context, String text) {
    final matches = RegExp(r'\*\*(.*?)\*\*').allMatches(text);
    if (matches.isEmpty) {
      return [TextSpan(text: text)];
    }

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }
}

sealed class _FaqBlock {
  const _FaqBlock();
}

class _FaqParagraph extends _FaqBlock {
  const _FaqParagraph(this.text);

  final String text;
}

class _FaqBulletList extends _FaqBlock {
  const _FaqBulletList(this.items);

  final List<String> items;
}

class _FaqGuide extends _FaqBlock {
  const _FaqGuide(this.text);

  final String text;
}

class _FaqItem {
  const _FaqItem({
    required this.question,
    required this.searchText,
    required this.answer,
  });

  final String question;
  final String searchText;
  final List<_FaqBlock> answer;
}

const _faqs = <_FaqItem>[
  _FaqItem(
    question: 'What is My Sphere?',
    searchText: 'app overview money manager finance personal dashboard',
    answer: [
      _FaqParagraph(
        'My Sphere is a **personal money management app** that helps you track salary, expenses, lending, borrowing, credit cards, SIPs, investments, goals, and monthly cashflow in one place.',
      ),
      _FaqGuide(
        'Think of it as a **money control room**. You enter what happened, and the app tells you how much is still available for the month.',
      ),
    ],
  ),
  _FaqItem(
    question: 'What does “Available” mean on Home?',
    searchText: 'available leftover balance salary month cashflow',
    answer: [
      _FaqParagraph(
        '**Available** means your **month cashflow left to use**. It is not your bank balance.',
      ),
      _FaqBulletList([
        '**Available increases** when salary or received money comes in.',
        '**Available decreases** when you spend, pay card bills, pay debt, invest, or add money to goals.',
      ]),
      _FaqGuide(
        'Use Available to answer one simple question: **How much money is left for this month?**',
      ),
    ],
  ),
  _FaqItem(
    question: 'Is Available the same as my bank account balance?',
    searchText: 'bank balance available difference not same',
    answer: [
      _FaqParagraph(
        'No. **Bank balance** is what the bank shows. **Available** is your monthly planning number inside My Sphere.',
      ),
      _FaqBulletList([
        'Your bank may include old savings, deposits, or money kept for future use.',
        'Available only looks at the selected month’s **income and outflows**.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'How do I download a statement or month-end audit PDF?',
    searchText:
        'month end audit pdf download report statement passbook credit debit balance august september october close',
    answer: [
      _FaqParagraph(
        'Open **Reports** from Profile, Settings, or Analytics. Records also has a **Statement** icon.',
      ),
      _FaqBulletList([
        '**Statement** lists every transaction from the 1st to the last entry, with credit, debit, and a running balance. Open **View** or download the PDF.',
        '**Month-end audit** is the close snapshot: In / Out, splits, cards, and cash taken from cards. Open **View** or download the PDF. Each month closes on its last calendar day — 31 Aug, 30 Sep, 31 Oct.',
        'Both PDFs use the ₹ symbol and names as you typed them. Android and iOS open the share sheet so you can save to Files, Drive, or WhatsApp.',
      ]),
      _FaqGuide(
        'You can download a live snapshot before the month ends. After the last day, that file is the closed month-end copy.',
      ),
    ],
  ),
  _FaqItem(
    question: 'How does the app calculate my monthly cashflow?',
    searchText: 'cashflow calculation formula available income outflow',
    answer: [
      _FaqParagraph(
        'The app uses a simple idea: **Available = total income - total outflow**.',
      ),
      _FaqBulletList([
        '**Income** can include salary, other income, and money received back from people who owe you.',
        '**Outflow** can include spend, credit-card bill payments, given money, debt paid, invested money, and goal contributions.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What should I add first when I start using the app?',
    searchText: 'setup start first time how to begin',
    answer: [
      _FaqBulletList([
        'Add your **salary** or regular income.',
        'Add your **credit cards** if you use them.',
        'Add any **ongoing EMI, borrowing, or lending**.',
        'Add **SIPs / investments** and **goals** if you track them monthly.',
      ]),
      _FaqGuide(
        'You do not need to add everything on day one. Start with the flows that affect your month the most.',
      ),
    ],
  ),
  _FaqItem(
    question: 'How should I add a normal expense?',
    searchText: 'expense add spend transaction cash upi bank',
    answer: [
      _FaqParagraph(
        'Add a transaction as **expense** when money leaves your own pocket for daily life.',
      ),
      _FaqBulletList([
        'Examples: food, travel, shopping, bills, health, entertainment.',
        'Choose the correct payment method such as **cash, UPI, bank transfer, or card**.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What does the Monthly toggle do on income and expense?',
    searchText: 'monthly recurring repeat salary rent bill template',
    answer: [
      _FaqParagraph(
        'Use **Monthly** when the same amount comes in or goes out every month — salary, rent, subscriptions, and similar.',
      ),
      _FaqBulletList([
        'When you save it, My Sphere remembers the item for future months.',
        'At the start of a fresh month, open **Preview this month** (Home, Records, or Settings → Monthly income & bills) to **approve** or **skip** each item before it hits your actual records.',
        'Change or pause monthly items anytime under **Settings → Monthly income & bills**.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'How do card purchases work in the app?',
    searchText: 'credit card purchase swipe outstanding spend',
    answer: [
      _FaqParagraph(
        'A **card swipe** increases card outstanding first. It does not reduce Available immediately like a direct cash expense.',
      ),
      _FaqGuide(
        'Available normally drops when you **pay the card bill**, because that is when money actually leaves your salary/bank side.',
      ),
    ],
  ),
  _FaqItem(
    question: 'How do credit-card bill payments affect calculations?',
    searchText: 'card bill payment outflow available bills',
    answer: [
      _FaqParagraph(
        'When you record a **credit-card bill payment**, it counts as **Card bills** in outflow and reduces Available.',
      ),
      _FaqBulletList([
        'Card swipes increase outstanding.',
        'Bill payments reduce outstanding and reduce monthly cashflow.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What is the difference between Spend and Card bills?',
    searchText: 'spend vs card bills difference',
    answer: [
      _FaqBulletList([
        '**Spend** = direct lifestyle expenses that hit your cash/UPI/bank side.',
        '**Card bills** = money paid to clear credit-card dues.',
      ]),
      _FaqParagraph(
        'This separation helps you see **how much you are spending** and **how much you are clearing from past card usage**.',
      ),
    ],
  ),
  _FaqItem(
    question: 'What does “Given” mean?',
    searchText: 'given lent out money to others',
    answer: [
      _FaqParagraph(
        '**Given** means money that left your side because you **lent it to someone** or paid on their behalf.',
      ),
      _FaqBulletList([
        'Cash lent to a person can count as Given.',
        'Some financed or EMI-style lending can behave differently depending on how it was created.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'How does “Received” work?',
    searchText: 'received lent recovery returned money repayment',
    answer: [
      _FaqParagraph(
        '**Received** means money that came back to you, usually from someone who owed you.',
      ),
      _FaqBulletList([
        'If a person repays cash, that can increase Available.',
        'If a payment is **pass-through**, Available stays the same. It is not salary income.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'I converted a card purchase to EMI. What should I add?',
    searchText:
        'card purchase convert emi swipe bank auto debit pass through lent borrowed',
    answer: [
      _FaqParagraph(
        'Stay on the **card**. Convert that swipe to **EMI** — do not add a second purchase, and do not use **Card purchase** in Split & Lend.',
      ),
      _FaqBulletList([
        '**Card purchase** in Split & Lend is a one-time swipe for someone, with no monthly plan.',
        '**EMI** is the monthly schedule after the bank converts the swipe.',
        'If you bought it for yourself, that EMI sits inside the card statement. **Pay bill** is the cash out and marks the EMI paid.',
        'If you bought it for someone else, turn on **Bought for someone else**. Collect what they pay you. That covers their part of this card and does not change Available. **Pay bill** still settles the card EMI inside the statement.',
      ]),
      _FaqGuide(
        'Collect what they owe you. Pay bill pays the card, and that EMI is inside the bill. Their money and that slice of the bill stay off Available.',
      ),
    ],
  ),
  _FaqItem(
    question: 'How do EMI records work?',
    searchText: 'emi lend borrowed pay receive schedule installments',
    answer: [
      _FaqParagraph(
        'EMI records create a **schedule of installments**. Cash and vendor EMIs are marked as each one is paid or received. A card EMI is marked when you **Pay bill** on that card.',
      ),
      _FaqBulletList([
        'A **lent EMI** usually means someone owes you in installments.',
        'A **borrowed EMI** usually means you owe a vendor or lender in installments.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What is a pass-through EMI payment?',
    searchText: 'pass through emi vendor balu payment not my money',
    answer: [
      _FaqParagraph(
        'A **pass-through** EMI payment is money that moves **through you but not for you**.',
      ),
      _FaqBulletList([
        'Example: Chand pays you for a TV, and that same amount is the EMI on your card.',
        'Collect it from them. It covers their part of the card. Available does not change.',
        'Pay the card with **Pay bill**. That slice is inside the statement, not a second salary expense.',
      ]),
      _FaqGuide(
        'Record what they paid you as pass-through, or convert the swipe with **Bought for someone else** so the pair is already linked.',
      ),
    ],
  ),
  _FaqItem(
    question: 'When should I link a lent EMI to a vendor EMI?',
    searchText: 'link lent emi borrowed vendor pass through',
    answer: [
      _FaqParagraph(
        'Link them when you **borrowed from a vendor/lender and then gave that same amount to someone else**.',
      ),
      _FaqBulletList([
        'The **lent EMI** is the person paying you back.',
        'The **borrowed EMI** is the vendor you still have to pay.',
      ]),
      _FaqGuide(
        'Linking keeps the pair together. Collect from them, and the card statement pays the bank side.',
      ),
    ],
  ),
  _FaqItem(
    question: 'How do SIP investments work?',
    searchText: 'sip mutual fund monthly payment investment',
    answer: [
      _FaqParagraph(
        'A SIP investment has a **monthly SIP amount** and a separate action to **record this month’s payment**.',
      ),
      _FaqBulletList([
        'The setup amount tells the app what your regular SIP usually is.',
        'Recording the payment tells the app that this month’s money actually went out.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'Does recording a SIP reduce Available?',
    searchText: 'sip available invested outflow deduction',
    answer: [
      _FaqParagraph(
        'Yes. When you **record a SIP payment**, it counts under **Invested** and reduces Available for that month.',
      ),
      _FaqGuide(
        'Just editing the SIP setup amount does not reduce Available. The deduction happens when you record the month’s payment.',
      ),
    ],
  ),
  _FaqItem(
    question: 'What happens if I delete a SIP investment?',
    searchText: 'delete sip investment duplicate transactions cleanup',
    answer: [
      _FaqParagraph(
        'Deleting a SIP investment also removes its linked payment transactions so they do not keep affecting your charts and calculations.',
      ),
      _FaqGuide(
        'If you delete and recreate an SIP, only the **current active investment** should affect outflow.',
      ),
    ],
  ),
  _FaqItem(
    question: 'Can I track cash or Post Office savings?',
    searchText:
        'savings cash in hand bank post office rd deposit investment add',
    answer: [
      _FaqParagraph(
        'Yes. On **Portfolio → Add**, pick **Savings**, then **Cash** or **Bank / Post office**. Enter the amount. Add more later and the pot just totals up — ₹10,000 then ₹5,000 shows ₹15,000.',
      ),
      _FaqGuide(
        'When you spend from that pot, choose **Paid from → Savings** on the expense. The pot goes down by the same amount.',
      ),
    ],
  ),
  _FaqItem(
    question: 'What does Paid from mean on an expense?',
    searchText: 'paid from salary savings pass through passon spend source',
    answer: [
      _FaqParagraph(
        'Every cash / UPI / bank expense asks **where the money came from**.',
      ),
      _FaqBulletList([
        '**Salary** uses this month’s Available. This is the usual case.',
        '**Savings** takes the amount out of a cash or bank / Post Office pot. Available does not change.',
        '**Pass-through** is someone else’s money moving through you. Available does not change. EMI already has this too.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'How do goals or sinking funds affect my month?',
    searchText: 'goals sinking fund monthly savings outflow',
    answer: [
      _FaqParagraph(
        'Adding savings to a goal counts as **Goals** outflow and reduces Available.',
      ),
      _FaqBulletList([
        'This helps you treat savings like a real monthly commitment.',
        'Goals appear separately so you can see planned saving vs normal spending.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What does the Outflow chart show?',
    searchText: 'outflow chart pie donut spend bills invested goals',
    answer: [
      _FaqParagraph('The Outflow chart shows where your month’s money went.'),
      _FaqBulletList([
        'Spend',
        'Card bills',
        'Given',
        'Debt paid',
        'Invested',
        'Goals',
      ]),
      _FaqGuide(
        'Tap the card to open the detailed breakdown in a bottom sheet.',
      ),
    ],
  ),
  _FaqItem(
    question: 'Why do I see negative Available?',
    searchText: 'negative available overspent over budget',
    answer: [
      _FaqParagraph(
        'Negative Available means your **outflow is higher than your income for that month**.',
      ),
      _FaqBulletList([
        'You may have spent too much.',
        'You may have paid large card bills, EMIs, SIPs, or goals in the same month.',
      ]),
      _FaqGuide(
        'Open the Available breakdown first. It shows exactly which section is pushing the number down.',
      ),
    ],
  ),
  _FaqItem(
    question: 'How should I use the Analytics screen?',
    searchText: 'analytics screen use summary discipline category',
    answer: [
      _FaqParagraph(
        'Analytics helps you understand **patterns**, not just balances.',
      ),
      _FaqBulletList([
        'Use **Outflow** to see the money split.',
        'Use **Spend by category** to see lifestyle spending.',
        'Use **Category discipline** to compare spending vs budgets.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'How do budgets work with this app?',
    searchText: 'budget category discipline spending limit',
    answer: [
      _FaqParagraph(
        'Budgets are category limits for the month. The app compares budgeted amounts with your category spending.',
      ),
      _FaqGuide(
        'Budgets help you control **Spend**. They do not replace card, EMI, or investment tracking.',
      ),
    ],
  ),
  _FaqItem(
    question: 'What is the best way to record borrowed money?',
    searchText: 'borrowed money loan vendor debt how to add',
    answer: [
      _FaqParagraph(
        'Add it under **Borrowed** when you owe money to a lender, vendor, or person.',
      ),
      _FaqBulletList([
        'Use **cash** if it was simple money in and out. That books **Taken** (In) when you receive it, and **Repay** (Out) when you return it.',
        'Use **EMI** if repayment happens in installments.',
        'Use **finance** if there is structured interest logic.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What is the best way to record money I gave to someone?',
    searchText: 'lent money gave to someone best method',
    answer: [
      _FaqParagraph('Add it under **Lent** when someone owes you money.'),
      _FaqBulletList([
        'Use **cash** for a direct loan.',
        'Use **EMI** if the person will pay you monthly.',
        'Use **card purchase** if you paid using a credit card for them.',
      ]),
    ],
  ),
  _FaqItem(
    question: 'What should I do if my numbers look wrong?',
    searchText: 'wrong numbers mismatch how to check debug',
    answer: [
      _FaqBulletList([
        'Open **Available** and inspect the breakdown.',
        'Check whether a card swipe was added as a purchase or bill payment.',
        'Check whether a lent or borrowed EMI was marked as normal or pass-through.',
        'Check whether an SIP was only edited or actually recorded for the month.',
      ]),
      _FaqGuide(
        'Usually the answer is in the **type of flow** you selected. The app depends on the correct flow to calculate properly.',
      ),
    ],
  ),
];
