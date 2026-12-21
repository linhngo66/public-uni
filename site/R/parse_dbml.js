const fs = require("fs");
const { Parser } = require("@dbml/core");

const [input, output] = process.argv.slice(2);
const db = new Parser().parse(fs.readFileSync(input, "utf8"), "dbmlv2");
const schema = db.schemas[0];

const tables = schema.tables.map((t) => ({
  name: t.name,
  note: t.note || "",
  columns: t.fields.map((f) => f.name),
}));

const refs = schema.refs.map((r) =>
  r.endpoints.map((e) => ({ table: e.tableName, column: e.fieldNames[0] }))
);

fs.writeFileSync(output, JSON.stringify({ tables, refs }, null, 2));
