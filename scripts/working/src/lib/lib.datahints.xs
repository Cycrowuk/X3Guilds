// ---------------------------------------------------------------
// Data hints: what data::get("key") returns, so the compiler can
// check the types of the variables that receive it.
//   #datahint "key" Type [value]
// Type is a data type name (Integer/Number, String, Table, Array,
// Sector, Ship, Station, ...), several can be given with |.
// The value is optional. A number also lets T() find the page id
// of a variable that is read with data::get (for --text).
// ---------------------------------------------------------------

// Guilds
#datahint "guilds.config" Table
#datahint "guilds.data" Table
#datahint "guilds.run" Integer
#datahint "main.universe" Sector

// Text pages (set by the setup scripts)
#datahint "pageid.guilds" Integer 9620
#datahint "pageid.boarding" Integer 9604
#datahint "pageid.tradesys" Integer 9616
#datahint "cycrow.casino.pageid" Integer 9611
#datahint "advjump.pageid" Integer 7539
