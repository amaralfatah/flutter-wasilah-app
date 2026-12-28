import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sararia_portfolio/core/utils/date_formatter.dart';
import 'package:sararia_portfolio/shared/widgets/labeled_field.dart';

/// Field tanggal dan jam: ketuk untuk memilih tanggal, lalu jam. Tidak bisa
/// memilih tanggal sesudah hari ini; jam di masa depan ditolak oleh
/// [validator] milik pemanggil.
class DateTimeField extends FormField<DateTime> {
  DateTimeField({
    required String label,
    required DateTime super.initialValue,
    required ValueChanged<DateTime> onChanged,
    super.key,
    super.validator,
  }) : super(
         builder: (field) {
           final context = field.context;
           final value = field.value ?? initialValue;

           Future<void> pick() async {
             final date = await showDatePicker(
               context: context,
               initialDate: value,
               firstDate: DateTime(2000),
               lastDate: DateTime.now(),
             );
             if (date == null || !context.mounted) {
               return;
             }
             final time = await showTimePicker(
               context: context,
               initialTime: TimeOfDay.fromDateTime(value),
             );
             if (time == null) {
               return;
             }
             final picked = DateTime(
               date.year,
               date.month,
               date.day,
               time.hour,
               time.minute,
             );
             field.didChange(picked);
             onChanged(picked);
           }

           return LabeledField(
             label: label,
             child: InkWell(
               borderRadius: const BorderRadius.all(Radius.circular(8)),
               onTap: () => unawaited(pick()),
               child: InputDecorator(
                 decoration: InputDecoration(
                   errorText: field.errorText,
                   suffixIcon: const Icon(
                     Icons.calendar_today_outlined,
                     size: 20,
                   ),
                 ),
                 child: Text(
                   formatFullDateTime(value, Localizations.localeOf(context)),
                   style: Theme.of(context).textTheme.bodyLarge,
                 ),
               ),
             ),
           );
         },
       );
}
