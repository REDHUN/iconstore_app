/// ─────────────────────────────────────────────────────────────────────────────
/// The "how we got here" column, worked out once and tested on its own.
///
/// Three rules the screen cannot be trusted to keep on its own:
///
/// 1. **It sums exactly.** The figure at the bottom is the figure in the
///    black card. The server caps total deductions and rounds the offer down
///    to the nearest ten rupees, so the lines it sends do not by themselves
///    reach the price it quotes; the difference is shown as its own named
///    line rather than left as a gap for the seller to find.
/// 2. **One question, one line.** A questionnaire can be configured so that
///    the bill both earns a bonus and attracts a deduction. Listing it twice,
///    once in green and once in red, reads as double-counting even when the
///    arithmetic is right, so the two are netted into the one line the one
///    question earned.
/// 3. **Plain language.** The server echoes the answer, not the reason, so a
///    line would read "No −₹19,250". Where the answer is a bare yes or no it
///    is paired with the question it answered.
///
/// Amounts are signed from the seller's point of view: negative takes money
/// away, positive adds it.
/// ─────────────────────────────────────────────────────────────────────────────
library;

/// What the client knows about one answer it sent, used to turn the server's
/// echo of the answer back into a reason.
class QuoteReason {
  /// The option name the quote comes back labelled with.
  final String label;

  /// The question this answered. Lines sharing a subject are netted, so one
  /// question can never appear as both a bonus and a deduction.
  final String subject;

  /// What to show on the line.
  final String reason;

  const QuoteReason({
    required this.label,
    required this.subject,
    required this.reason,
  });

  /// Built from a question payload and the answer chosen within it.
  ///
  /// The option's own name is used when it is a statement — "Original charger
  /// missing" says why by itself. A bare yes or no does not, so it is paired
  /// with the question, minus its question mark.
  factory QuoteReason.of(
    Map<String, dynamic> question,
    Map<String, dynamic> option,
  ) {
    final label = '${option['name'] ?? ''}'.trim();
    final asked = '${question['question'] ?? ''}'.trim();
    final bare = const {
      'yes',
      'no',
      'none',
      'n/a',
      'na',
      'not sure',
      'other',
    }.contains(label.toLowerCase());

    final reason = bare && asked.isNotEmpty
        ? '${asked.replaceAll(RegExp(r'\s*\?+\s*$'), '')} \u2014 $label'
        : (label.isEmpty ? asked : label);

    return QuoteReason(
      label: label,
      subject: '${question['id'] ?? asked}',
      reason: reason,
    );
  }
}

/// One line of the breakdown.
class QuoteLine {
  final String reason;

  /// Signed in the seller's favour: negative takes away, positive adds.
  final num amount;

  const QuoteLine({required this.reason, required this.amount});

  bool get isBonus => amount > 0;
}

class QuoteBreakdown {
  /// The figure the deductions come off: the best this variant can fetch.
  final num base;
  final String baseLabel;

  final List<QuoteLine> lines;

  /// What the seller is offered. Equal to [base] plus every line.
  final num total;

  const QuoteBreakdown({
    required this.base,
    required this.baseLabel,
    required this.lines,
    required this.total,
  });

  /// True when the column adds up, which it always should.
  bool get sumsExactly =>
      (base + lines.fold<num>(0, (a, l) => a + l.amount) - total).abs() < 0.5;

  /// From the `/sell/quote` payload.
  ///
  /// [reasons] are the answers the client sent, in any order; a server line
  /// whose label matches none of them keeps the label it arrived with, so an
  /// unrecognised line is still shown rather than silently dropped.
  factory QuoteBreakdown.of(
    Map<String, dynamic> quote, {
    String? baseLabel,
    List<QuoteReason> reasons = const [],
  }) {
    final base = (quote['max_price'] as num?) ?? 0;
    final total = (quote['price'] as num?) ?? 0;

    // Labels repeat — six questions answered "No" come back as six lines all
    // labelled "No" — so each reason is consumed once, in the order the
    // server listed them.
    final pool = [...reasons];
    QuoteReason? take(String label) {
      final i = pool.indexWhere(
        (r) => r.label.toLowerCase() == label.toLowerCase(),
      );
      return i < 0 ? null : pool.removeAt(i);
    }

    // Netted per subject, in the order each subject first appeared.
    final order = <String>[];
    final amounts = <String, num>{};
    final best = <String, ({num weight, String reason})>{};

    for (final raw in (quote['deductions'] as List?) ?? const []) {
      final row = Map<String, dynamic>.from(raw as Map);
      final label = '${row['label'] ?? ''}'.trim();
      // The server states a deduction as a positive number. The seller sees
      // it as money taken away, so it is negated here, once, rather than at
      // every place a line is drawn.
      final amount = -((row['amount'] as num?) ?? 0);
      if (amount == 0) continue;

      final match = take(label);
      final subject = match?.subject ?? 'label:${label.toLowerCase()}';
      final reason = match?.reason ?? (label.isEmpty ? 'Adjustment' : label);

      if (!amounts.containsKey(subject)) {
        order.add(subject);
        amounts[subject] = 0;
      }
      amounts[subject] = amounts[subject]! + amount;
      // The netted line is named after whichever side moved the most money:
      // a bill worth more as a bonus than it costs as a deduction should read
      // as the bonus it ends up being.
      final weight = amount.abs();
      if ((best[subject]?.weight ?? -1) < weight) {
        best[subject] = (weight: weight, reason: reason);
      }
    }

    final lines = <QuoteLine>[
      for (final subject in order)
        if (amounts[subject] != 0)
          QuoteLine(reason: best[subject]!.reason, amount: amounts[subject]!),
    ];

    // Whatever the server did that the lines do not explain — the cap on
    // total deductions, the rounding down to the nearest ten rupees — gets a
    // line of its own, so the column reaches the price instead of ending
    // near it.
    final residual =
        total - (base + lines.fold<num>(0, (a, l) => a + l.amount));
    if (residual.abs() >= 0.5) {
      lines.add(
        QuoteLine(
          reason: residual < 0
              ? (residual > -10
                    ? 'Rounded down to the nearest \u20b910'
                    : 'Maximum offer for this condition')
              : 'Deduction capped in your favour',
          amount: residual,
        ),
      );
    }

    return QuoteBreakdown(
      base: base,
      baseLabel: baseLabel == null || baseLabel.isEmpty
          ? 'Max price for this phone'
          : baseLabel,
      lines: lines,
      total: total,
    );
  }
}
