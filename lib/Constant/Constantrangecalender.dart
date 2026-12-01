
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomCalendar extends StatefulWidget {
  final Function(DateTime? fromDate, DateTime? toDate, bool isRange) onApply;

  final DateTime? initialDate;
  final DateTime? initialFromDate;
  final DateTime? initialToDate;

  const CustomCalendar({
    super.key,
    required this.onApply,
    this.initialDate,
    this.initialFromDate,
    this.initialToDate,
  });

  @override
  State<CustomCalendar> createState() => _CustomCalendarState();
}

class _CustomCalendarState extends State<CustomCalendar> {

  final Color primaryColor = const Color(0xFFA83A12);
  final Color lightColor = const Color(0xFFFFEEE7);

  late DateTime currentMonth;

  DateTime? selectedDate;
  DateTime? fromDate;
  DateTime? toDate;

  bool isRange = false;

  final List<String> months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December'
  ];

  final List<String> weekdays = [
    'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'
  ];

  @override
  void initState() {
    super.initState();

    currentMonth = widget.initialDate ?? DateTime.now();

    selectedDate = widget.initialDate;
    fromDate = widget.initialFromDate;
    toDate = widget.initialToDate;
  }

  String formatDate(DateTime? date) {
    if (date == null) return '';

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  bool sameDate(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;

    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  void selectDate(DateTime date) {
    setState(() {

      if (!isRange) {
        selectedDate = date;
        fromDate = date;
        toDate = date;
      } else {

        if (fromDate == null || toDate != null) {
          fromDate = date;
          toDate = null;
        } else {
          if (date.isBefore(fromDate!)) {
            toDate = fromDate;
            fromDate = date;
          } else {
            toDate = date;
          }
        }
      }

    });
  }

  void changeMonth(int value) {
    setState(() {
      currentMonth = DateTime(
        currentMonth.year,
        currentMonth.month + value,
      );
    });
  }

  Widget buildCalendarDays() {

    DateTime firstDay = DateTime(
      currentMonth.year,
      currentMonth.month,
      1,
    );

    int startingDay = firstDay.weekday % 7;

    DateTime startDate = firstDay.subtract(
      Duration(days: startingDay),
    );

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 42,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1.45,
      ),
      itemBuilder: (context, index) {

        DateTime date = startDate.add(Duration(days: index));

        bool isCurrentMonth =
            date.month == currentMonth.month;

        bool isSelected = !isRange && sameDate(date, selectedDate);

        bool isStart = isRange && sameDate(date, fromDate);
        bool isEnd = isRange && sameDate(date, toDate);

        bool isBetween = isRange &&
            fromDate != null &&
            toDate != null &&
            date.isAfter(fromDate!) &&
            date.isBefore(toDate!);

        bool isHighlighted = isSelected || isStart || isEnd;

        return GestureDetector(
          onTap: () => selectDate(date),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: isHighlighted
                  ? primaryColor
                  : isBetween
                  ? lightColor
                  : Colors.transparent,
              shape: isHighlighted
                  ? BoxShape.circle
                  : BoxShape.rectangle,
              borderRadius: isBetween
                  ? BorderRadius.circular(5)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              '${date.day}',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: isHighlighted
                    ? FontWeight.w500
                    : FontWeight.w500,
                color: isHighlighted
                    ? Colors.white
                    : !isCurrentMonth
                    ? Colors.grey.shade400
                    : Colors.black87,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildModeButton(String title, bool range) {

    bool selected = isRange == range;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            isRange = range;

            if (range) {
              fromDate = selectedDate;
              toDate = null;
            } else {
              selectedDate = fromDate ?? DateTime.now();
              fromDate = selectedDate;
              toDate = selectedDate;
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_month,
                size: 23,
                color: selected ? Colors.white : primaryColor,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              // Single Date / Date Range

              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    buildModeButton('Single Date', false),
                    buildModeButton('Date Range', true),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Month Navigation

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [

                  IconButton(
                    onPressed: () => changeMonth(-1),
                    icon: const Icon(Icons.arrow_back_ios),
                  ),

                  Text(
                    '${months[currentMonth.month - 1]} ${currentMonth.year}',
                    style:  GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  IconButton(
                    onPressed: () => changeMonth(1),
                    icon: const Icon(Icons.arrow_forward_ios),
                  ),

                ],
              ),

              const SizedBox(height: 2),

              // Weekdays

              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: weekdays.map((day) {
                    return Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 5),

              // Calendar Dates

              buildCalendarDays(),

              const SizedBox(height: 8),

              // From and To Date

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: lightColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [

                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month,
                            color: primaryColor,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'From: ${formatDate(isRange ? fromDate : selectedDate)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      width: 1,
                      height: 28,
                      color: primaryColor.withOpacity(0.3),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month,
                            color: primaryColor,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'To: ${formatDate(isRange ? toDate : selectedDate)}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Clear and Apply Buttons

              Row(
                children: [

                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          selectedDate = null;
                          fromDate = null;
                          toDate = null;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: BorderSide(color: primaryColor),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {

                        if (isRange && fromDate == null) return;
                        if (isRange && toDate == null) return;
                        if (!isRange && selectedDate == null) return;

                        widget.onApply(
                          isRange ? fromDate : selectedDate,
                          isRange ? toDate : selectedDate,
                          isRange,
                        );

                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Apply',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                ],
              ),

            ],
          ),
        ),
      ),
    );
  }
}


// Anywhere Call Karne Ke Liye Function

void showCustomCalendar({
  required BuildContext context,
  required Function(DateTime? fromDate, DateTime? toDate, bool isRange) onApply,
  DateTime? initialDate,
  DateTime? initialFromDate,
  DateTime? initialToDate,
}) {

  showDialog(
    context: context,
    builder: (context) {
      return CustomCalendar(
        onApply: onApply,
        initialDate: initialDate,
        initialFromDate: initialFromDate,
        initialToDate: initialToDate,
      );
    },
  );
}
