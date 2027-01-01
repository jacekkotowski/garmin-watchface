// Monkey C -> JS for the harness. Floats are F objects so that integer division is honest.
const P = require('@markw65/prettier-plugin-monkeyc').default.parsers.monkeyc;
const fs = require('fs'), path = require('path');
const OPS = { '+': 'add', '-': 'sub', '*': 'mul', '/': 'div', '%': 'mod' };
let cls = null;
function strip(n) { while (n && n.type === 'BinaryExpression' && n.operator === 'as') n = n.left; return n; }
function sym(n) { return JSON.stringify(':' + n.argument.name); }
function e(n) {
  if (!n) return 'null';
  switch (n.type) {
    case 'Literal':
      if (typeof n.value === 'number') {
        const r = n.raw;
        if (/^0x/i.test(r)) return r;
        return /d$/i.test(r) && !/^0x/i.test(r) ? '$dbl(' + parseFloat(r) + ')' : /[.fdFD]/.test(r) ? '$f(' + parseFloat(r) + ')' : String(parseInt(r));
      }
      if (typeof n.value === 'string') return n.raw[0] === "'" ? JSON.stringify(n.value) : n.raw;
      return String(n.value);
    case 'Identifier': return n.name === 'self' || n.name === 'me' ? 'this' : n.name === 'Rez' ? '$Rez' : n.name;
    case 'ThisExpression': return 'this';
    case 'ParenthesizedExpression': return '(' + e(n.expression) + ')';
    case 'ArrayExpression': return '[' + n.elements.map(e).join(',') + ']';
    case 'ObjectExpression': return '$d([' + n.properties.map(p => '[' + e(p.key) + ',' + e(p.value) + ']').join(',') + '])';
    case 'UnaryExpression':
      if (n.operator === ':') return sym(n);
      if (n.operator === '-') return '$neg(' + e(n.argument) + ')';
      if (n.operator === '$') return '$G.' + n.argument.name;
      return n.operator + '(' + e(n.argument) + ')';
    case 'BinaryExpression': {
      const o = n.operator;
      if (o === 'as') return e(n.left);
      if (o === 'has') return '$has(' + e(n.left) + ',' + e(n.right) + ')';
      if (o === 'instanceof') return '$is(' + e(n.left) + ',' + e(n.right) + ')';
      if (OPS[o]) return '$' + OPS[o] + '(' + e(n.left) + ',' + e(n.right) + ')';
      if (o === '==' || o === '!=') return (o === '!=' ? '!' : '') + '$eq(' + e(n.left) + ',' + e(n.right) + ')';
      if (['<', '>', '<=', '>='].includes(o)) return '($n(' + e(n.left) + ')' + o + '$n(' + e(n.right) + '))';
      return '(' + e(n.left) + o + e(n.right) + ')';
    }
    case 'LogicalExpression': return '(' + e(n.left) + (n.operator === 'and' ? '&&' : n.operator === 'or' ? '||' : n.operator) + e(n.right) + ')';
    case 'ConditionalExpression': return '(' + e(n.test) + '?' + e(n.consequent) + ':' + e(n.alternate) + ')';
    case 'AssignmentExpression': {
      const t = strip(n.left);
      const o = n.operator === '=' ? null : OPS[n.operator.slice(0, -1)];
      if (t.type === 'MemberExpression' && t.computed) {
        const v = o ? '$' + o + '(' + e(t) + ',' + e(n.right) + ')' : e(n.right);
        return '$set(' + e(t.object) + ',' + e(t.property) + ',' + v + ')';
      }
      return e(t) + '=' + (o ? '$' + o + '(' + e(t) + ',' + e(n.right) + ')' : e(n.right));
    }
    case 'UpdateExpression': return e(n.argument) + '=$' + (n.operator === '++' ? 'add' : 'sub') + '(' + e(n.argument) + ',1)';
    case 'MemberExpression': return n.computed ? '$get(' + e(n.object) + ',' + e(n.property) + ')' : e(n.object) + '.' + n.property.name;
    case 'SizedArrayExpression': return '$arr(' + e(n.size) + ')';
    case 'NewExpression': {
      const c = strip(n.callee || n.argument);
      if (c.type === 'SizedArrayExpression' || !n.arguments) return '$arr(' + e(c.size || n.size) + ')';
      return '$new(' + e(c) + ',[' + n.arguments.map(e).join(',') + '])';
    }
    case 'CallExpression': {
      const c = n.callee, a = n.arguments.map(e).join(',');
      if (c.type === 'MemberExpression' && !c.computed) {
        const o = strip(c.object);
        if (o.type === 'Identifier' && cls && o.name === cls.sup) return '$sup(' + cls.supx + ',"' + c.property.name + '").call(this' + (a ? ',' + a : '') + ')';
        if (c.property.name === 'method') return '$m(' + e(c.object) + ',' + a + ')';
        return '$call(' + e(c.object) + ',"' + c.property.name + '",[' + a + '])';
      }
      if (c.name === 'method') return '$m(this,' + a + ')';
      return e(c) + '(' + a + ')';
    }
    case 'SequenceExpression': return n.expressions.map(e).join(',');
    default: throw new Error('expr ' + n.type + ' ' + JSON.stringify(n, (k, v) => k === 'loc' ? undefined : v).slice(0, 300));
  }
}
function decl(n) { return 'let ' + n.declarations.map(d => strip(d.id).name + '=' + (d.init ? e(d.init) : 'null')).join(','); }
function s(n) {
  if (!n) return '';
  switch (n.type) {
    case 'BlockStatement': return '{' + n.body.map(s).join('\n') + '}';
    case 'VariableDeclaration': return decl(n) + ';';
    case 'ExpressionStatement': return e(n.expression) + ';';
    case 'ReturnStatement': return 'return ' + (n.argument ? e(n.argument) : '') + ';';
    case 'IfStatement': return 'if(' + e(n.test) + ')' + s(n.consequent) + (n.alternate ? ' else ' + s(n.alternate) : '');
    case 'ForStatement': return 'for(' + (n.init ? (n.init.type === 'VariableDeclaration' ? decl(n.init) : e(n.init)) : '') + ';' + (n.test ? e(n.test) : '') + ';' + (n.update ? e(n.update) : '') + ')' + s(n.body);
    case 'WhileStatement': return 'while(' + e(n.test) + ')' + s(n.body);
    case 'DoWhileStatement': return 'do ' + s(n.body) + ' while(' + e(n.test) + ');';
    case 'BreakStatement': return 'break;';
    case 'ContinueStatement': return 'continue;';
    case 'SwitchStatement': return 'switch($k(' + e(n.discriminant) + ')){' + n.cases.map(c => (c.test ? 'case $k(' + e(c.test) + '):' : 'default:') + c.consequent.map(s).join('\n')).join('\n') + '}';
    case 'TryStatement': {
      let h = n.handler; if (h && h.type === 'CatchClauses') h = h.catches[0];
      const p = h && strip(h.param);
      return 'try' + s(n.block) + (h ? 'catch(' + (p ? (p.left ? p.left.name : p.name) : '_') + ')' + s(h.body) : '') + (n.finalizer ? 'finally' + s(n.finalizer) : '');
    }
    case 'ThrowStatement': return 'throw ' + e(n.argument) + ';';
    default: throw new Error('stmt ' + n.type);
  }
}
function fn(n, self) {
  const ps = (n.params || []).map(p => strip(p).name);
  return 'function(' + ps.map((_, i) => '$p' + i).join(',') + '){with(' + self + '){' + ps.map((p, i) => 'let ' + p + '=$p' + i + ';').join('') + s(n.body) + '}}';
}
function members(body, T, self, ctx) {
  let stat = '', init = '';
  for (const m0 of body) {
    const m = m0.item || m0;
    switch (m.type) {
      case 'FunctionDeclaration': stat += '$def(' + T + ',"' + m.id.name + '",' + fn(m, self) + ');\n'; break;
      case 'VariableDeclaration':
        for (const d of m.declarations) {
          const i = strip(d.id).name, v = d.init ? e(d.init) : 'null';
          if (ctx === 'class' && m.kind === 'var') init += 'this.' + i + '=' + v + ';';
          else stat += '$def(' + T + ',"' + i + '",null);with(' + T + '){' + T + '.' + i + '=' + v + ';}\n';
        }
        break;
      case 'EnumDeclaration': {
        let v = 0;
        for (const x of m.body.members) { if (x.init) v = x.init.value; stat += '$def(' + T + ',"' + (x.id || x).name + '",' + v + ');\n'; v++; }
        break;
      }
      case 'ClassDeclaration': stat += klass(m, T); break;
      case 'ModuleDeclaration': stat += mod(m, T); break;
      case 'ImportModule': case 'Using': case 'TypedefDeclaration': break;
      default: throw new Error('member ' + m.type);
    }
  }
  return [stat, init];
}
function klass(n, T) {
  const supx = n.superClass ? e(n.superClass) : null, keep = cls;
  cls = { sup: supx ? supx.split('.').pop() : null, supx };
  const [st, init] = members(n.body.body, '$P', 'this', 'class');
  cls = keep;
  return T + '.' + n.id.name + '=$class(' + (supx ? '()=>' + supx : 'null') + ',function($P){with(' + T + '){' + st + '}},function(){with(' + T + ')with(this){' + init + '}},"' + n.id.name + '");\n';
}
function mod(n, T) {
  const [st] = members(n.body.body, '$M', '$M', 'module'), nm = n.id.name;
  return '(function(){var $M=' + T + '.' + nm + '=' + T + '.' + nm + '||{};with($M){' + st + '}})();\n';
}
function build(dirs) {
  const mods = [], cl = [];
  for (const d of dirs) for (const f of fs.readdirSync(d)) {
    if (!f.endsWith('.mc')) continue;
    for (const x0 of P.parse(fs.readFileSync(path.join(d, f), 'utf8'), {}).body) {
      const x = x0.item || x0;
      if (x.type === 'ModuleDeclaration') mods.push(x); else if (x.type === 'ClassDeclaration') cl.push(x);
    }
  }
  const order = m => { const i = ['Dial', 'Signs', 'Tools', 'Countdown'].indexOf(m.id.name); return i < 0 ? 9 : i; };
  mods.sort((a, b) => order(a) - order(b));
  return mods.map(m => mod(m, '$G')).join('') + cl.map(c => klass(c, '$G')).join('');
}
fs.writeFileSync(process.argv[2], build(process.argv.slice(3)));
