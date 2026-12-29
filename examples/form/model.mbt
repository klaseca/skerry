// ///|
// #derive(Eq)
// priv enum EmailFormat {
//   PlainText
//   Html
// }

// ///|
// fn EmailFormat::label(self : EmailFormat) -> String {
//   match self {
//     PlainText => "Plain text"
//     Html => "HTML"
//   }
// }

// ///|
// priv struct FormModel {
//   name : @reactive.Signal[String]
//   email : @reactive.Signal[String]
//   format : @reactive.Signal[EmailFormat]
//   accepted : @reactive.Signal[Bool]
//   name_touched : @reactive.Signal[Bool]
//   email_touched : @reactive.Signal[Bool]
//   attempted : @reactive.Signal[Bool]
//   submitted : @reactive.Signal[String?]
// }

// ///|
// fn FormModel::FormModel() -> FormModel {
//   {
//     name: @reactive.signal(""),
//     email: @reactive.signal(""),
//     format: @reactive.signal(PlainText),
//     accepted: @reactive.signal(false),
//     name_touched: @reactive.signal(false),
//     email_touched: @reactive.signal(false),
//     attempted: @reactive.signal(false),
//     submitted: @reactive.signal(None),
//   }
// }

// ///|
// fn FormModel::name_error(self : FormModel) -> String? {
//   if self.name.get().trim().is_empty() {
//     Some("Enter your name.")
//   } else {
//     None
//   }
// }

// ///|
// fn FormModel::email_error(self : FormModel) -> String? {
//   let value = self.email.get().trim().to_owned()
//   if value.is_empty() {
//     Some("Enter your email address.")
//   } else {
//     // A small example rule, not a complete email-address parser.
//     let parts = value.split("@").collect()
//     match parts {
//       [mailbox, domain] if !mailbox.is_empty() &&
//         !domain.is_empty() &&
//         !domain.has_prefix(".") &&
//         !domain.has_suffix(".") &&
//         domain.contains(".") &&
//         !value.contains(" ") &&
//         !value.contains("\t") &&
//         !value.contains("\n") => None
//       _ => Some("Use an address such as name@example.com.")
//     }
//   }
// }

// ///|
// fn FormModel::valid(self : FormModel) -> Bool {
//   self.name_error() is None && self.email_error() is None && self.accepted.get()
// }

// ///|
// fn FormModel::submit(self : FormModel) -> Unit {
//   @reactive.batch(fn() {
//     self.attempted.set(true)
//     if self.valid() {
//       self.submitted.set(
//         Some(
//           "Saved \{self.name.get().trim()} <\{self.email.get().trim()}> [\{self.format.get().label()}]",
//         ),
//       )
//     } else {
//       self.submitted.set(None)
//     }
//   })
// }

// ///|
// fn FormModel::changed(self : FormModel) -> Unit {
//   if self.submitted.peek() is Some(_) {
//     self.submitted.set(None)
//   }
// }
