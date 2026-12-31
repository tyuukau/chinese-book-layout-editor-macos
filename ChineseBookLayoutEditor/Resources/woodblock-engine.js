var WoodblockEngine = (() => {
  var __create = Object.create;
  var __defProp = Object.defineProperty;
  var __getOwnPropDesc = Object.getOwnPropertyDescriptor;
  var __getOwnPropNames = Object.getOwnPropertyNames;
  var __getProtoOf = Object.getPrototypeOf;
  var __hasOwnProp = Object.prototype.hasOwnProperty;
  var __commonJS = (cb, mod) => function __require() {
    try {
      return mod || (0, cb[__getOwnPropNames(cb)[0]])((mod = { exports: {} }).exports, mod), mod.exports;
    } catch (e) {
      throw mod = 0, e;
    }
  };
  var __export = (target, all) => {
    for (var name in all)
      __defProp(target, name, { get: all[name], enumerable: true });
  };
  var __copyProps = (to, from, except, desc) => {
    if (from && typeof from === "object" || typeof from === "function") {
      for (let key of __getOwnPropNames(from))
        if (!__hasOwnProp.call(to, key) && key !== except)
          __defProp(to, key, { get: () => from[key], enumerable: !(desc = __getOwnPropDesc(from, key)) || desc.enumerable });
    }
    return to;
  };
  var __toESM = (mod, isNodeMode, target) => (target = mod != null ? __create(__getProtoOf(mod)) : {}, __copyProps(
    // If the importer is in node compatibility mode or this is not an ESM
    // file that has been converted to a CommonJS file using a Babel-
    // compatible transform (i.e. "__esModule" has not been set), then set
    // "default" to the CommonJS "module.exports" for node compatibility.
    isNodeMode || !mod || !mod.__esModule ? __defProp(target, "default", { value: mod, enumerable: true }) : target,
    mod
  ));
  var __toCommonJS = (mod) => __copyProps(__defProp({}, "__esModule", { value: true }), mod);

  // node_modules/clipper-lib/clipper.js
  var require_clipper = __commonJS({
    "node_modules/clipper-lib/clipper.js"(exports, module) {
      (function() {
        "use strict";
        var ClipperLib3 = {};
        ClipperLib3.version = "6.4.2.2";
        ClipperLib3.use_lines = true;
        ClipperLib3.use_xyz = false;
        var isNode = false;
        if (typeof module !== "undefined" && module.exports) {
          module.exports = ClipperLib3;
          isNode = true;
        } else {
          if (typeof define === "function" && define.amd) {
            define(ClipperLib3);
          }
          if (typeof document !== "undefined") window.ClipperLib = ClipperLib3;
          else self["ClipperLib"] = ClipperLib3;
        }
        var navigator_appName;
        if (!isNode) {
          var nav = navigator.userAgent.toString().toLowerCase();
          navigator_appName = navigator.appName;
        } else {
          var nav = "chrome";
          navigator_appName = "Netscape";
        }
        var browser = {};
        if (nav.indexOf("chrome") != -1 && nav.indexOf("chromium") == -1) browser.chrome = 1;
        else browser.chrome = 0;
        if (nav.indexOf("chromium") != -1) browser.chromium = 1;
        else browser.chromium = 0;
        if (nav.indexOf("safari") != -1 && nav.indexOf("chrome") == -1 && nav.indexOf("chromium") == -1) browser.safari = 1;
        else browser.safari = 0;
        if (nav.indexOf("firefox") != -1) browser.firefox = 1;
        else browser.firefox = 0;
        if (nav.indexOf("firefox/17") != -1) browser.firefox17 = 1;
        else browser.firefox17 = 0;
        if (nav.indexOf("firefox/15") != -1) browser.firefox15 = 1;
        else browser.firefox15 = 0;
        if (nav.indexOf("firefox/3") != -1) browser.firefox3 = 1;
        else browser.firefox3 = 0;
        if (nav.indexOf("opera") != -1) browser.opera = 1;
        else browser.opera = 0;
        if (nav.indexOf("msie 10") != -1) browser.msie10 = 1;
        else browser.msie10 = 0;
        if (nav.indexOf("msie 9") != -1) browser.msie9 = 1;
        else browser.msie9 = 0;
        if (nav.indexOf("msie 8") != -1) browser.msie8 = 1;
        else browser.msie8 = 0;
        if (nav.indexOf("msie 7") != -1) browser.msie7 = 1;
        else browser.msie7 = 0;
        if (nav.indexOf("msie ") != -1) browser.msie = 1;
        else browser.msie = 0;
        ClipperLib3.biginteger_used = null;
        var dbits;
        var canary = 244837814094590;
        var j_lm = (canary & 16777215) == 15715070;
        function BigInteger(a, b, c) {
          ClipperLib3.biginteger_used = 1;
          if (a != null)
            if ("number" == typeof a && "undefined" == typeof b) this.fromInt(a);
            else if ("number" == typeof a) this.fromNumber(a, b, c);
            else if (b == null && "string" != typeof a) this.fromString(a, 256);
            else this.fromString(a, b);
        }
        function nbi() {
          return new BigInteger(null, void 0, void 0);
        }
        function am1(i, x, w, j, c, n) {
          while (--n >= 0) {
            var v = x * this[i++] + w[j] + c;
            c = Math.floor(v / 67108864);
            w[j++] = v & 67108863;
          }
          return c;
        }
        function am2(i, x, w, j, c, n) {
          var xl = x & 32767, xh = x >> 15;
          while (--n >= 0) {
            var l = this[i] & 32767;
            var h = this[i++] >> 15;
            var m = xh * l + h * xl;
            l = xl * l + ((m & 32767) << 15) + w[j] + (c & 1073741823);
            c = (l >>> 30) + (m >>> 15) + xh * h + (c >>> 30);
            w[j++] = l & 1073741823;
          }
          return c;
        }
        function am3(i, x, w, j, c, n) {
          var xl = x & 16383, xh = x >> 14;
          while (--n >= 0) {
            var l = this[i] & 16383;
            var h = this[i++] >> 14;
            var m = xh * l + h * xl;
            l = xl * l + ((m & 16383) << 14) + w[j] + c;
            c = (l >> 28) + (m >> 14) + xh * h;
            w[j++] = l & 268435455;
          }
          return c;
        }
        if (j_lm && navigator_appName == "Microsoft Internet Explorer") {
          BigInteger.prototype.am = am2;
          dbits = 30;
        } else if (j_lm && navigator_appName != "Netscape") {
          BigInteger.prototype.am = am1;
          dbits = 26;
        } else {
          BigInteger.prototype.am = am3;
          dbits = 28;
        }
        BigInteger.prototype.DB = dbits;
        BigInteger.prototype.DM = (1 << dbits) - 1;
        BigInteger.prototype.DV = 1 << dbits;
        var BI_FP = 52;
        BigInteger.prototype.FV = Math.pow(2, BI_FP);
        BigInteger.prototype.F1 = BI_FP - dbits;
        BigInteger.prototype.F2 = 2 * dbits - BI_FP;
        var BI_RM = "0123456789abcdefghijklmnopqrstuvwxyz";
        var BI_RC = new Array();
        var rr, vv;
        rr = "0".charCodeAt(0);
        for (vv = 0; vv <= 9; ++vv) BI_RC[rr++] = vv;
        rr = "a".charCodeAt(0);
        for (vv = 10; vv < 36; ++vv) BI_RC[rr++] = vv;
        rr = "A".charCodeAt(0);
        for (vv = 10; vv < 36; ++vv) BI_RC[rr++] = vv;
        function int2char(n) {
          return BI_RM.charAt(n);
        }
        function intAt(s, i) {
          var c = BI_RC[s.charCodeAt(i)];
          return c == null ? -1 : c;
        }
        function bnpCopyTo(r) {
          for (var i = this.t - 1; i >= 0; --i) r[i] = this[i];
          r.t = this.t;
          r.s = this.s;
        }
        function bnpFromInt(x) {
          this.t = 1;
          this.s = x < 0 ? -1 : 0;
          if (x > 0) this[0] = x;
          else if (x < -1) this[0] = x + this.DV;
          else this.t = 0;
        }
        function nbv(i) {
          var r = nbi();
          r.fromInt(i);
          return r;
        }
        function bnpFromString(s, b) {
          var k;
          if (b == 16) k = 4;
          else if (b == 8) k = 3;
          else if (b == 256) k = 8;
          else if (b == 2) k = 1;
          else if (b == 32) k = 5;
          else if (b == 4) k = 2;
          else {
            this.fromRadix(s, b);
            return;
          }
          this.t = 0;
          this.s = 0;
          var i = s.length, mi = false, sh = 0;
          while (--i >= 0) {
            var x = k == 8 ? s[i] & 255 : intAt(s, i);
            if (x < 0) {
              if (s.charAt(i) == "-") mi = true;
              continue;
            }
            mi = false;
            if (sh == 0)
              this[this.t++] = x;
            else if (sh + k > this.DB) {
              this[this.t - 1] |= (x & (1 << this.DB - sh) - 1) << sh;
              this[this.t++] = x >> this.DB - sh;
            } else
              this[this.t - 1] |= x << sh;
            sh += k;
            if (sh >= this.DB) sh -= this.DB;
          }
          if (k == 8 && (s[0] & 128) != 0) {
            this.s = -1;
            if (sh > 0) this[this.t - 1] |= (1 << this.DB - sh) - 1 << sh;
          }
          this.clamp();
          if (mi) BigInteger.ZERO.subTo(this, this);
        }
        function bnpClamp() {
          var c = this.s & this.DM;
          while (this.t > 0 && this[this.t - 1] == c) --this.t;
        }
        function bnToString(b) {
          if (this.s < 0) return "-" + this.negate().toString(b);
          var k;
          if (b == 16) k = 4;
          else if (b == 8) k = 3;
          else if (b == 2) k = 1;
          else if (b == 32) k = 5;
          else if (b == 4) k = 2;
          else return this.toRadix(b);
          var km = (1 << k) - 1, d, m = false, r = "", i = this.t;
          var p = this.DB - i * this.DB % k;
          if (i-- > 0) {
            if (p < this.DB && (d = this[i] >> p) > 0) {
              m = true;
              r = int2char(d);
            }
            while (i >= 0) {
              if (p < k) {
                d = (this[i] & (1 << p) - 1) << k - p;
                d |= this[--i] >> (p += this.DB - k);
              } else {
                d = this[i] >> (p -= k) & km;
                if (p <= 0) {
                  p += this.DB;
                  --i;
                }
              }
              if (d > 0) m = true;
              if (m) r += int2char(d);
            }
          }
          return m ? r : "0";
        }
        function bnNegate() {
          var r = nbi();
          BigInteger.ZERO.subTo(this, r);
          return r;
        }
        function bnAbs() {
          return this.s < 0 ? this.negate() : this;
        }
        function bnCompareTo(a) {
          var r = this.s - a.s;
          if (r != 0) return r;
          var i = this.t;
          r = i - a.t;
          if (r != 0) return this.s < 0 ? -r : r;
          while (--i >= 0)
            if ((r = this[i] - a[i]) != 0) return r;
          return 0;
        }
        function nbits(x) {
          var r = 1, t2;
          if ((t2 = x >>> 16) != 0) {
            x = t2;
            r += 16;
          }
          if ((t2 = x >> 8) != 0) {
            x = t2;
            r += 8;
          }
          if ((t2 = x >> 4) != 0) {
            x = t2;
            r += 4;
          }
          if ((t2 = x >> 2) != 0) {
            x = t2;
            r += 2;
          }
          if ((t2 = x >> 1) != 0) {
            x = t2;
            r += 1;
          }
          return r;
        }
        function bnBitLength() {
          if (this.t <= 0) return 0;
          return this.DB * (this.t - 1) + nbits(this[this.t - 1] ^ this.s & this.DM);
        }
        function bnpDLShiftTo(n, r) {
          var i;
          for (i = this.t - 1; i >= 0; --i) r[i + n] = this[i];
          for (i = n - 1; i >= 0; --i) r[i] = 0;
          r.t = this.t + n;
          r.s = this.s;
        }
        function bnpDRShiftTo(n, r) {
          for (var i = n; i < this.t; ++i) r[i - n] = this[i];
          r.t = Math.max(this.t - n, 0);
          r.s = this.s;
        }
        function bnpLShiftTo(n, r) {
          var bs = n % this.DB;
          var cbs = this.DB - bs;
          var bm = (1 << cbs) - 1;
          var ds = Math.floor(n / this.DB), c = this.s << bs & this.DM, i;
          for (i = this.t - 1; i >= 0; --i) {
            r[i + ds + 1] = this[i] >> cbs | c;
            c = (this[i] & bm) << bs;
          }
          for (i = ds - 1; i >= 0; --i) r[i] = 0;
          r[ds] = c;
          r.t = this.t + ds + 1;
          r.s = this.s;
          r.clamp();
        }
        function bnpRShiftTo(n, r) {
          r.s = this.s;
          var ds = Math.floor(n / this.DB);
          if (ds >= this.t) {
            r.t = 0;
            return;
          }
          var bs = n % this.DB;
          var cbs = this.DB - bs;
          var bm = (1 << bs) - 1;
          r[0] = this[ds] >> bs;
          for (var i = ds + 1; i < this.t; ++i) {
            r[i - ds - 1] |= (this[i] & bm) << cbs;
            r[i - ds] = this[i] >> bs;
          }
          if (bs > 0) r[this.t - ds - 1] |= (this.s & bm) << cbs;
          r.t = this.t - ds;
          r.clamp();
        }
        function bnpSubTo(a, r) {
          var i = 0, c = 0, m = Math.min(a.t, this.t);
          while (i < m) {
            c += this[i] - a[i];
            r[i++] = c & this.DM;
            c >>= this.DB;
          }
          if (a.t < this.t) {
            c -= a.s;
            while (i < this.t) {
              c += this[i];
              r[i++] = c & this.DM;
              c >>= this.DB;
            }
            c += this.s;
          } else {
            c += this.s;
            while (i < a.t) {
              c -= a[i];
              r[i++] = c & this.DM;
              c >>= this.DB;
            }
            c -= a.s;
          }
          r.s = c < 0 ? -1 : 0;
          if (c < -1) r[i++] = this.DV + c;
          else if (c > 0) r[i++] = c;
          r.t = i;
          r.clamp();
        }
        function bnpMultiplyTo(a, r) {
          var x = this.abs(), y = a.abs();
          var i = x.t;
          r.t = i + y.t;
          while (--i >= 0) r[i] = 0;
          for (i = 0; i < y.t; ++i) r[i + x.t] = x.am(0, y[i], r, i, 0, x.t);
          r.s = 0;
          r.clamp();
          if (this.s != a.s) BigInteger.ZERO.subTo(r, r);
        }
        function bnpSquareTo(r) {
          var x = this.abs();
          var i = r.t = 2 * x.t;
          while (--i >= 0) r[i] = 0;
          for (i = 0; i < x.t - 1; ++i) {
            var c = x.am(i, x[i], r, 2 * i, 0, 1);
            if ((r[i + x.t] += x.am(i + 1, 2 * x[i], r, 2 * i + 1, c, x.t - i - 1)) >= x.DV) {
              r[i + x.t] -= x.DV;
              r[i + x.t + 1] = 1;
            }
          }
          if (r.t > 0) r[r.t - 1] += x.am(i, x[i], r, 2 * i, 0, 1);
          r.s = 0;
          r.clamp();
        }
        function bnpDivRemTo(m, q, r) {
          var pm = m.abs();
          if (pm.t <= 0) return;
          var pt = this.abs();
          if (pt.t < pm.t) {
            if (q != null) q.fromInt(0);
            if (r != null) this.copyTo(r);
            return;
          }
          if (r == null) r = nbi();
          var y = nbi(), ts = this.s, ms = m.s;
          var nsh = this.DB - nbits(pm[pm.t - 1]);
          if (nsh > 0) {
            pm.lShiftTo(nsh, y);
            pt.lShiftTo(nsh, r);
          } else {
            pm.copyTo(y);
            pt.copyTo(r);
          }
          var ys = y.t;
          var y0 = y[ys - 1];
          if (y0 == 0) return;
          var yt = y0 * (1 << this.F1) + (ys > 1 ? y[ys - 2] >> this.F2 : 0);
          var d1 = this.FV / yt, d2 = (1 << this.F1) / yt, e = 1 << this.F2;
          var i = r.t, j = i - ys, t2 = q == null ? nbi() : q;
          y.dlShiftTo(j, t2);
          if (r.compareTo(t2) >= 0) {
            r[r.t++] = 1;
            r.subTo(t2, r);
          }
          BigInteger.ONE.dlShiftTo(ys, t2);
          t2.subTo(y, y);
          while (y.t < ys) y[y.t++] = 0;
          while (--j >= 0) {
            var qd = r[--i] == y0 ? this.DM : Math.floor(r[i] * d1 + (r[i - 1] + e) * d2);
            if ((r[i] += y.am(0, qd, r, j, 0, ys)) < qd) {
              y.dlShiftTo(j, t2);
              r.subTo(t2, r);
              while (r[i] < --qd) r.subTo(t2, r);
            }
          }
          if (q != null) {
            r.drShiftTo(ys, q);
            if (ts != ms) BigInteger.ZERO.subTo(q, q);
          }
          r.t = ys;
          r.clamp();
          if (nsh > 0) r.rShiftTo(nsh, r);
          if (ts < 0) BigInteger.ZERO.subTo(r, r);
        }
        function bnMod(a) {
          var r = nbi();
          this.abs().divRemTo(a, null, r);
          if (this.s < 0 && r.compareTo(BigInteger.ZERO) > 0) a.subTo(r, r);
          return r;
        }
        function Classic(m) {
          this.m = m;
        }
        function cConvert(x) {
          if (x.s < 0 || x.compareTo(this.m) >= 0) return x.mod(this.m);
          else return x;
        }
        function cRevert(x) {
          return x;
        }
        function cReduce(x) {
          x.divRemTo(this.m, null, x);
        }
        function cMulTo(x, y, r) {
          x.multiplyTo(y, r);
          this.reduce(r);
        }
        function cSqrTo(x, r) {
          x.squareTo(r);
          this.reduce(r);
        }
        Classic.prototype.convert = cConvert;
        Classic.prototype.revert = cRevert;
        Classic.prototype.reduce = cReduce;
        Classic.prototype.mulTo = cMulTo;
        Classic.prototype.sqrTo = cSqrTo;
        function bnpInvDigit() {
          if (this.t < 1) return 0;
          var x = this[0];
          if ((x & 1) == 0) return 0;
          var y = x & 3;
          y = y * (2 - (x & 15) * y) & 15;
          y = y * (2 - (x & 255) * y) & 255;
          y = y * (2 - ((x & 65535) * y & 65535)) & 65535;
          y = y * (2 - x * y % this.DV) % this.DV;
          return y > 0 ? this.DV - y : -y;
        }
        function Montgomery(m) {
          this.m = m;
          this.mp = m.invDigit();
          this.mpl = this.mp & 32767;
          this.mph = this.mp >> 15;
          this.um = (1 << m.DB - 15) - 1;
          this.mt2 = 2 * m.t;
        }
        function montConvert(x) {
          var r = nbi();
          x.abs().dlShiftTo(this.m.t, r);
          r.divRemTo(this.m, null, r);
          if (x.s < 0 && r.compareTo(BigInteger.ZERO) > 0) this.m.subTo(r, r);
          return r;
        }
        function montRevert(x) {
          var r = nbi();
          x.copyTo(r);
          this.reduce(r);
          return r;
        }
        function montReduce(x) {
          while (x.t <= this.mt2)
            x[x.t++] = 0;
          for (var i = 0; i < this.m.t; ++i) {
            var j = x[i] & 32767;
            var u0 = j * this.mpl + ((j * this.mph + (x[i] >> 15) * this.mpl & this.um) << 15) & x.DM;
            j = i + this.m.t;
            x[j] += this.m.am(0, u0, x, i, 0, this.m.t);
            while (x[j] >= x.DV) {
              x[j] -= x.DV;
              x[++j]++;
            }
          }
          x.clamp();
          x.drShiftTo(this.m.t, x);
          if (x.compareTo(this.m) >= 0) x.subTo(this.m, x);
        }
        function montSqrTo(x, r) {
          x.squareTo(r);
          this.reduce(r);
        }
        function montMulTo(x, y, r) {
          x.multiplyTo(y, r);
          this.reduce(r);
        }
        Montgomery.prototype.convert = montConvert;
        Montgomery.prototype.revert = montRevert;
        Montgomery.prototype.reduce = montReduce;
        Montgomery.prototype.mulTo = montMulTo;
        Montgomery.prototype.sqrTo = montSqrTo;
        function bnpIsEven() {
          return (this.t > 0 ? this[0] & 1 : this.s) == 0;
        }
        function bnpExp(e, z) {
          if (e > 4294967295 || e < 1) return BigInteger.ONE;
          var r = nbi(), r2 = nbi(), g = z.convert(this), i = nbits(e) - 1;
          g.copyTo(r);
          while (--i >= 0) {
            z.sqrTo(r, r2);
            if ((e & 1 << i) > 0) z.mulTo(r2, g, r);
            else {
              var t2 = r;
              r = r2;
              r2 = t2;
            }
          }
          return z.revert(r);
        }
        function bnModPowInt(e, m) {
          var z;
          if (e < 256 || m.isEven()) z = new Classic(m);
          else z = new Montgomery(m);
          return this.exp(e, z);
        }
        BigInteger.prototype.copyTo = bnpCopyTo;
        BigInteger.prototype.fromInt = bnpFromInt;
        BigInteger.prototype.fromString = bnpFromString;
        BigInteger.prototype.clamp = bnpClamp;
        BigInteger.prototype.dlShiftTo = bnpDLShiftTo;
        BigInteger.prototype.drShiftTo = bnpDRShiftTo;
        BigInteger.prototype.lShiftTo = bnpLShiftTo;
        BigInteger.prototype.rShiftTo = bnpRShiftTo;
        BigInteger.prototype.subTo = bnpSubTo;
        BigInteger.prototype.multiplyTo = bnpMultiplyTo;
        BigInteger.prototype.squareTo = bnpSquareTo;
        BigInteger.prototype.divRemTo = bnpDivRemTo;
        BigInteger.prototype.invDigit = bnpInvDigit;
        BigInteger.prototype.isEven = bnpIsEven;
        BigInteger.prototype.exp = bnpExp;
        BigInteger.prototype.toString = bnToString;
        BigInteger.prototype.negate = bnNegate;
        BigInteger.prototype.abs = bnAbs;
        BigInteger.prototype.compareTo = bnCompareTo;
        BigInteger.prototype.bitLength = bnBitLength;
        BigInteger.prototype.mod = bnMod;
        BigInteger.prototype.modPowInt = bnModPowInt;
        BigInteger.ZERO = nbv(0);
        BigInteger.ONE = nbv(1);
        function bnClone() {
          var r = nbi();
          this.copyTo(r);
          return r;
        }
        function bnIntValue() {
          if (this.s < 0) {
            if (this.t == 1) return this[0] - this.DV;
            else if (this.t == 0) return -1;
          } else if (this.t == 1) return this[0];
          else if (this.t == 0) return 0;
          return (this[1] & (1 << 32 - this.DB) - 1) << this.DB | this[0];
        }
        function bnByteValue() {
          return this.t == 0 ? this.s : this[0] << 24 >> 24;
        }
        function bnShortValue() {
          return this.t == 0 ? this.s : this[0] << 16 >> 16;
        }
        function bnpChunkSize(r) {
          return Math.floor(Math.LN2 * this.DB / Math.log(r));
        }
        function bnSigNum() {
          if (this.s < 0) return -1;
          else if (this.t <= 0 || this.t == 1 && this[0] <= 0) return 0;
          else return 1;
        }
        function bnpToRadix(b) {
          if (b == null) b = 10;
          if (this.signum() == 0 || b < 2 || b > 36) return "0";
          var cs = this.chunkSize(b);
          var a = Math.pow(b, cs);
          var d = nbv(a), y = nbi(), z = nbi(), r = "";
          this.divRemTo(d, y, z);
          while (y.signum() > 0) {
            r = (a + z.intValue()).toString(b).substr(1) + r;
            y.divRemTo(d, y, z);
          }
          return z.intValue().toString(b) + r;
        }
        function bnpFromRadix(s, b) {
          this.fromInt(0);
          if (b == null) b = 10;
          var cs = this.chunkSize(b);
          var d = Math.pow(b, cs), mi = false, j = 0, w = 0;
          for (var i = 0; i < s.length; ++i) {
            var x = intAt(s, i);
            if (x < 0) {
              if (s.charAt(i) == "-" && this.signum() == 0) mi = true;
              continue;
            }
            w = b * w + x;
            if (++j >= cs) {
              this.dMultiply(d);
              this.dAddOffset(w, 0);
              j = 0;
              w = 0;
            }
          }
          if (j > 0) {
            this.dMultiply(Math.pow(b, j));
            this.dAddOffset(w, 0);
          }
          if (mi) BigInteger.ZERO.subTo(this, this);
        }
        function bnpFromNumber(a, b, c) {
          if ("number" == typeof b) {
            if (a < 2) this.fromInt(1);
            else {
              this.fromNumber(a, c);
              if (!this.testBit(a - 1))
                this.bitwiseTo(BigInteger.ONE.shiftLeft(a - 1), op_or, this);
              if (this.isEven()) this.dAddOffset(1, 0);
              while (!this.isProbablePrime(b)) {
                this.dAddOffset(2, 0);
                if (this.bitLength() > a) this.subTo(BigInteger.ONE.shiftLeft(a - 1), this);
              }
            }
          } else {
            var x = new Array(), t2 = a & 7;
            x.length = (a >> 3) + 1;
            b.nextBytes(x);
            if (t2 > 0) x[0] &= (1 << t2) - 1;
            else x[0] = 0;
            this.fromString(x, 256);
          }
        }
        function bnToByteArray() {
          var i = this.t, r = new Array();
          r[0] = this.s;
          var p = this.DB - i * this.DB % 8, d, k = 0;
          if (i-- > 0) {
            if (p < this.DB && (d = this[i] >> p) != (this.s & this.DM) >> p)
              r[k++] = d | this.s << this.DB - p;
            while (i >= 0) {
              if (p < 8) {
                d = (this[i] & (1 << p) - 1) << 8 - p;
                d |= this[--i] >> (p += this.DB - 8);
              } else {
                d = this[i] >> (p -= 8) & 255;
                if (p <= 0) {
                  p += this.DB;
                  --i;
                }
              }
              if ((d & 128) != 0) d |= -256;
              if (k == 0 && (this.s & 128) != (d & 128)) ++k;
              if (k > 0 || d != this.s) r[k++] = d;
            }
          }
          return r;
        }
        function bnEquals(a) {
          return this.compareTo(a) == 0;
        }
        function bnMin(a) {
          return this.compareTo(a) < 0 ? this : a;
        }
        function bnMax(a) {
          return this.compareTo(a) > 0 ? this : a;
        }
        function bnpBitwiseTo(a, op, r) {
          var i, f, m = Math.min(a.t, this.t);
          for (i = 0; i < m; ++i) r[i] = op(this[i], a[i]);
          if (a.t < this.t) {
            f = a.s & this.DM;
            for (i = m; i < this.t; ++i) r[i] = op(this[i], f);
            r.t = this.t;
          } else {
            f = this.s & this.DM;
            for (i = m; i < a.t; ++i) r[i] = op(f, a[i]);
            r.t = a.t;
          }
          r.s = op(this.s, a.s);
          r.clamp();
        }
        function op_and(x, y) {
          return x & y;
        }
        function bnAnd(a) {
          var r = nbi();
          this.bitwiseTo(a, op_and, r);
          return r;
        }
        function op_or(x, y) {
          return x | y;
        }
        function bnOr(a) {
          var r = nbi();
          this.bitwiseTo(a, op_or, r);
          return r;
        }
        function op_xor(x, y) {
          return x ^ y;
        }
        function bnXor(a) {
          var r = nbi();
          this.bitwiseTo(a, op_xor, r);
          return r;
        }
        function op_andnot(x, y) {
          return x & ~y;
        }
        function bnAndNot(a) {
          var r = nbi();
          this.bitwiseTo(a, op_andnot, r);
          return r;
        }
        function bnNot() {
          var r = nbi();
          for (var i = 0; i < this.t; ++i) r[i] = this.DM & ~this[i];
          r.t = this.t;
          r.s = ~this.s;
          return r;
        }
        function bnShiftLeft(n) {
          var r = nbi();
          if (n < 0) this.rShiftTo(-n, r);
          else this.lShiftTo(n, r);
          return r;
        }
        function bnShiftRight(n) {
          var r = nbi();
          if (n < 0) this.lShiftTo(-n, r);
          else this.rShiftTo(n, r);
          return r;
        }
        function lbit(x) {
          if (x == 0) return -1;
          var r = 0;
          if ((x & 65535) == 0) {
            x >>= 16;
            r += 16;
          }
          if ((x & 255) == 0) {
            x >>= 8;
            r += 8;
          }
          if ((x & 15) == 0) {
            x >>= 4;
            r += 4;
          }
          if ((x & 3) == 0) {
            x >>= 2;
            r += 2;
          }
          if ((x & 1) == 0) ++r;
          return r;
        }
        function bnGetLowestSetBit() {
          for (var i = 0; i < this.t; ++i)
            if (this[i] != 0) return i * this.DB + lbit(this[i]);
          if (this.s < 0) return this.t * this.DB;
          return -1;
        }
        function cbit(x) {
          var r = 0;
          while (x != 0) {
            x &= x - 1;
            ++r;
          }
          return r;
        }
        function bnBitCount() {
          var r = 0, x = this.s & this.DM;
          for (var i = 0; i < this.t; ++i) r += cbit(this[i] ^ x);
          return r;
        }
        function bnTestBit(n) {
          var j = Math.floor(n / this.DB);
          if (j >= this.t) return this.s != 0;
          return (this[j] & 1 << n % this.DB) != 0;
        }
        function bnpChangeBit(n, op) {
          var r = BigInteger.ONE.shiftLeft(n);
          this.bitwiseTo(r, op, r);
          return r;
        }
        function bnSetBit(n) {
          return this.changeBit(n, op_or);
        }
        function bnClearBit(n) {
          return this.changeBit(n, op_andnot);
        }
        function bnFlipBit(n) {
          return this.changeBit(n, op_xor);
        }
        function bnpAddTo(a, r) {
          var i = 0, c = 0, m = Math.min(a.t, this.t);
          while (i < m) {
            c += this[i] + a[i];
            r[i++] = c & this.DM;
            c >>= this.DB;
          }
          if (a.t < this.t) {
            c += a.s;
            while (i < this.t) {
              c += this[i];
              r[i++] = c & this.DM;
              c >>= this.DB;
            }
            c += this.s;
          } else {
            c += this.s;
            while (i < a.t) {
              c += a[i];
              r[i++] = c & this.DM;
              c >>= this.DB;
            }
            c += a.s;
          }
          r.s = c < 0 ? -1 : 0;
          if (c > 0) r[i++] = c;
          else if (c < -1) r[i++] = this.DV + c;
          r.t = i;
          r.clamp();
        }
        function bnAdd(a) {
          var r = nbi();
          this.addTo(a, r);
          return r;
        }
        function bnSubtract(a) {
          var r = nbi();
          this.subTo(a, r);
          return r;
        }
        function bnMultiply(a) {
          var r = nbi();
          this.multiplyTo(a, r);
          return r;
        }
        function bnSquare() {
          var r = nbi();
          this.squareTo(r);
          return r;
        }
        function bnDivide(a) {
          var r = nbi();
          this.divRemTo(a, r, null);
          return r;
        }
        function bnRemainder(a) {
          var r = nbi();
          this.divRemTo(a, null, r);
          return r;
        }
        function bnDivideAndRemainder(a) {
          var q = nbi(), r = nbi();
          this.divRemTo(a, q, r);
          return new Array(q, r);
        }
        function bnpDMultiply(n) {
          this[this.t] = this.am(0, n - 1, this, 0, 0, this.t);
          ++this.t;
          this.clamp();
        }
        function bnpDAddOffset(n, w) {
          if (n == 0) return;
          while (this.t <= w) this[this.t++] = 0;
          this[w] += n;
          while (this[w] >= this.DV) {
            this[w] -= this.DV;
            if (++w >= this.t) this[this.t++] = 0;
            ++this[w];
          }
        }
        function NullExp() {
        }
        function nNop(x) {
          return x;
        }
        function nMulTo(x, y, r) {
          x.multiplyTo(y, r);
        }
        function nSqrTo(x, r) {
          x.squareTo(r);
        }
        NullExp.prototype.convert = nNop;
        NullExp.prototype.revert = nNop;
        NullExp.prototype.mulTo = nMulTo;
        NullExp.prototype.sqrTo = nSqrTo;
        function bnPow(e) {
          return this.exp(e, new NullExp());
        }
        function bnpMultiplyLowerTo(a, n, r) {
          var i = Math.min(this.t + a.t, n);
          r.s = 0;
          r.t = i;
          while (i > 0) r[--i] = 0;
          var j;
          for (j = r.t - this.t; i < j; ++i) r[i + this.t] = this.am(0, a[i], r, i, 0, this.t);
          for (j = Math.min(a.t, n); i < j; ++i) this.am(0, a[i], r, i, 0, n - i);
          r.clamp();
        }
        function bnpMultiplyUpperTo(a, n, r) {
          --n;
          var i = r.t = this.t + a.t - n;
          r.s = 0;
          while (--i >= 0) r[i] = 0;
          for (i = Math.max(n - this.t, 0); i < a.t; ++i)
            r[this.t + i - n] = this.am(n - i, a[i], r, 0, 0, this.t + i - n);
          r.clamp();
          r.drShiftTo(1, r);
        }
        function Barrett(m) {
          this.r2 = nbi();
          this.q3 = nbi();
          BigInteger.ONE.dlShiftTo(2 * m.t, this.r2);
          this.mu = this.r2.divide(m);
          this.m = m;
        }
        function barrettConvert(x) {
          if (x.s < 0 || x.t > 2 * this.m.t) return x.mod(this.m);
          else if (x.compareTo(this.m) < 0) return x;
          else {
            var r = nbi();
            x.copyTo(r);
            this.reduce(r);
            return r;
          }
        }
        function barrettRevert(x) {
          return x;
        }
        function barrettReduce(x) {
          x.drShiftTo(this.m.t - 1, this.r2);
          if (x.t > this.m.t + 1) {
            x.t = this.m.t + 1;
            x.clamp();
          }
          this.mu.multiplyUpperTo(this.r2, this.m.t + 1, this.q3);
          this.m.multiplyLowerTo(this.q3, this.m.t + 1, this.r2);
          while (x.compareTo(this.r2) < 0) x.dAddOffset(1, this.m.t + 1);
          x.subTo(this.r2, x);
          while (x.compareTo(this.m) >= 0) x.subTo(this.m, x);
        }
        function barrettSqrTo(x, r) {
          x.squareTo(r);
          this.reduce(r);
        }
        function barrettMulTo(x, y, r) {
          x.multiplyTo(y, r);
          this.reduce(r);
        }
        Barrett.prototype.convert = barrettConvert;
        Barrett.prototype.revert = barrettRevert;
        Barrett.prototype.reduce = barrettReduce;
        Barrett.prototype.mulTo = barrettMulTo;
        Barrett.prototype.sqrTo = barrettSqrTo;
        function bnModPow(e, m) {
          var i = e.bitLength(), k, r = nbv(1), z;
          if (i <= 0) return r;
          else if (i < 18) k = 1;
          else if (i < 48) k = 3;
          else if (i < 144) k = 4;
          else if (i < 768) k = 5;
          else k = 6;
          if (i < 8)
            z = new Classic(m);
          else if (m.isEven())
            z = new Barrett(m);
          else
            z = new Montgomery(m);
          var g = new Array(), n = 3, k1 = k - 1, km = (1 << k) - 1;
          g[1] = z.convert(this);
          if (k > 1) {
            var g2 = nbi();
            z.sqrTo(g[1], g2);
            while (n <= km) {
              g[n] = nbi();
              z.mulTo(g2, g[n - 2], g[n]);
              n += 2;
            }
          }
          var j = e.t - 1, w, is1 = true, r2 = nbi(), t2;
          i = nbits(e[j]) - 1;
          while (j >= 0) {
            if (i >= k1) w = e[j] >> i - k1 & km;
            else {
              w = (e[j] & (1 << i + 1) - 1) << k1 - i;
              if (j > 0) w |= e[j - 1] >> this.DB + i - k1;
            }
            n = k;
            while ((w & 1) == 0) {
              w >>= 1;
              --n;
            }
            if ((i -= n) < 0) {
              i += this.DB;
              --j;
            }
            if (is1) {
              g[w].copyTo(r);
              is1 = false;
            } else {
              while (n > 1) {
                z.sqrTo(r, r2);
                z.sqrTo(r2, r);
                n -= 2;
              }
              if (n > 0) z.sqrTo(r, r2);
              else {
                t2 = r;
                r = r2;
                r2 = t2;
              }
              z.mulTo(r2, g[w], r);
            }
            while (j >= 0 && (e[j] & 1 << i) == 0) {
              z.sqrTo(r, r2);
              t2 = r;
              r = r2;
              r2 = t2;
              if (--i < 0) {
                i = this.DB - 1;
                --j;
              }
            }
          }
          return z.revert(r);
        }
        function bnGCD(a) {
          var x = this.s < 0 ? this.negate() : this.clone();
          var y = a.s < 0 ? a.negate() : a.clone();
          if (x.compareTo(y) < 0) {
            var t2 = x;
            x = y;
            y = t2;
          }
          var i = x.getLowestSetBit(), g = y.getLowestSetBit();
          if (g < 0) return x;
          if (i < g) g = i;
          if (g > 0) {
            x.rShiftTo(g, x);
            y.rShiftTo(g, y);
          }
          while (x.signum() > 0) {
            if ((i = x.getLowestSetBit()) > 0) x.rShiftTo(i, x);
            if ((i = y.getLowestSetBit()) > 0) y.rShiftTo(i, y);
            if (x.compareTo(y) >= 0) {
              x.subTo(y, x);
              x.rShiftTo(1, x);
            } else {
              y.subTo(x, y);
              y.rShiftTo(1, y);
            }
          }
          if (g > 0) y.lShiftTo(g, y);
          return y;
        }
        function bnpModInt(n) {
          if (n <= 0) return 0;
          var d = this.DV % n, r = this.s < 0 ? n - 1 : 0;
          if (this.t > 0)
            if (d == 0) r = this[0] % n;
            else
              for (var i = this.t - 1; i >= 0; --i) r = (d * r + this[i]) % n;
          return r;
        }
        function bnModInverse(m) {
          var ac = m.isEven();
          if (this.isEven() && ac || m.signum() == 0) return BigInteger.ZERO;
          var u = m.clone(), v = this.clone();
          var a = nbv(1), b = nbv(0), c = nbv(0), d = nbv(1);
          while (u.signum() != 0) {
            while (u.isEven()) {
              u.rShiftTo(1, u);
              if (ac) {
                if (!a.isEven() || !b.isEven()) {
                  a.addTo(this, a);
                  b.subTo(m, b);
                }
                a.rShiftTo(1, a);
              } else if (!b.isEven()) b.subTo(m, b);
              b.rShiftTo(1, b);
            }
            while (v.isEven()) {
              v.rShiftTo(1, v);
              if (ac) {
                if (!c.isEven() || !d.isEven()) {
                  c.addTo(this, c);
                  d.subTo(m, d);
                }
                c.rShiftTo(1, c);
              } else if (!d.isEven()) d.subTo(m, d);
              d.rShiftTo(1, d);
            }
            if (u.compareTo(v) >= 0) {
              u.subTo(v, u);
              if (ac) a.subTo(c, a);
              b.subTo(d, b);
            } else {
              v.subTo(u, v);
              if (ac) c.subTo(a, c);
              d.subTo(b, d);
            }
          }
          if (v.compareTo(BigInteger.ONE) != 0) return BigInteger.ZERO;
          if (d.compareTo(m) >= 0) return d.subtract(m);
          if (d.signum() < 0) d.addTo(m, d);
          else return d;
          if (d.signum() < 0) return d.add(m);
          else return d;
        }
        var lowprimes = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131, 137, 139, 149, 151, 157, 163, 167, 173, 179, 181, 191, 193, 197, 199, 211, 223, 227, 229, 233, 239, 241, 251, 257, 263, 269, 271, 277, 281, 283, 293, 307, 311, 313, 317, 331, 337, 347, 349, 353, 359, 367, 373, 379, 383, 389, 397, 401, 409, 419, 421, 431, 433, 439, 443, 449, 457, 461, 463, 467, 479, 487, 491, 499, 503, 509, 521, 523, 541, 547, 557, 563, 569, 571, 577, 587, 593, 599, 601, 607, 613, 617, 619, 631, 641, 643, 647, 653, 659, 661, 673, 677, 683, 691, 701, 709, 719, 727, 733, 739, 743, 751, 757, 761, 769, 773, 787, 797, 809, 811, 821, 823, 827, 829, 839, 853, 857, 859, 863, 877, 881, 883, 887, 907, 911, 919, 929, 937, 941, 947, 953, 967, 971, 977, 983, 991, 997];
        var lplim = (1 << 26) / lowprimes[lowprimes.length - 1];
        function bnIsProbablePrime(t2) {
          var i, x = this.abs();
          if (x.t == 1 && x[0] <= lowprimes[lowprimes.length - 1]) {
            for (i = 0; i < lowprimes.length; ++i)
              if (x[0] == lowprimes[i]) return true;
            return false;
          }
          if (x.isEven()) return false;
          i = 1;
          while (i < lowprimes.length) {
            var m = lowprimes[i], j = i + 1;
            while (j < lowprimes.length && m < lplim) m *= lowprimes[j++];
            m = x.modInt(m);
            while (i < j)
              if (m % lowprimes[i++] == 0) return false;
          }
          return x.millerRabin(t2);
        }
        function bnpMillerRabin(t2) {
          var n1 = this.subtract(BigInteger.ONE);
          var k = n1.getLowestSetBit();
          if (k <= 0) return false;
          var r = n1.shiftRight(k);
          t2 = t2 + 1 >> 1;
          if (t2 > lowprimes.length) t2 = lowprimes.length;
          var a = nbi();
          for (var i = 0; i < t2; ++i) {
            a.fromInt(lowprimes[Math.floor(Math.random() * lowprimes.length)]);
            var y = a.modPow(r, this);
            if (y.compareTo(BigInteger.ONE) != 0 && y.compareTo(n1) != 0) {
              var j = 1;
              while (j++ < k && y.compareTo(n1) != 0) {
                y = y.modPowInt(2, this);
                if (y.compareTo(BigInteger.ONE) == 0) return false;
              }
              if (y.compareTo(n1) != 0) return false;
            }
          }
          return true;
        }
        BigInteger.prototype.chunkSize = bnpChunkSize;
        BigInteger.prototype.toRadix = bnpToRadix;
        BigInteger.prototype.fromRadix = bnpFromRadix;
        BigInteger.prototype.fromNumber = bnpFromNumber;
        BigInteger.prototype.bitwiseTo = bnpBitwiseTo;
        BigInteger.prototype.changeBit = bnpChangeBit;
        BigInteger.prototype.addTo = bnpAddTo;
        BigInteger.prototype.dMultiply = bnpDMultiply;
        BigInteger.prototype.dAddOffset = bnpDAddOffset;
        BigInteger.prototype.multiplyLowerTo = bnpMultiplyLowerTo;
        BigInteger.prototype.multiplyUpperTo = bnpMultiplyUpperTo;
        BigInteger.prototype.modInt = bnpModInt;
        BigInteger.prototype.millerRabin = bnpMillerRabin;
        BigInteger.prototype.clone = bnClone;
        BigInteger.prototype.intValue = bnIntValue;
        BigInteger.prototype.byteValue = bnByteValue;
        BigInteger.prototype.shortValue = bnShortValue;
        BigInteger.prototype.signum = bnSigNum;
        BigInteger.prototype.toByteArray = bnToByteArray;
        BigInteger.prototype.equals = bnEquals;
        BigInteger.prototype.min = bnMin;
        BigInteger.prototype.max = bnMax;
        BigInteger.prototype.and = bnAnd;
        BigInteger.prototype.or = bnOr;
        BigInteger.prototype.xor = bnXor;
        BigInteger.prototype.andNot = bnAndNot;
        BigInteger.prototype.not = bnNot;
        BigInteger.prototype.shiftLeft = bnShiftLeft;
        BigInteger.prototype.shiftRight = bnShiftRight;
        BigInteger.prototype.getLowestSetBit = bnGetLowestSetBit;
        BigInteger.prototype.bitCount = bnBitCount;
        BigInteger.prototype.testBit = bnTestBit;
        BigInteger.prototype.setBit = bnSetBit;
        BigInteger.prototype.clearBit = bnClearBit;
        BigInteger.prototype.flipBit = bnFlipBit;
        BigInteger.prototype.add = bnAdd;
        BigInteger.prototype.subtract = bnSubtract;
        BigInteger.prototype.multiply = bnMultiply;
        BigInteger.prototype.divide = bnDivide;
        BigInteger.prototype.remainder = bnRemainder;
        BigInteger.prototype.divideAndRemainder = bnDivideAndRemainder;
        BigInteger.prototype.modPow = bnModPow;
        BigInteger.prototype.modInverse = bnModInverse;
        BigInteger.prototype.pow = bnPow;
        BigInteger.prototype.gcd = bnGCD;
        BigInteger.prototype.isProbablePrime = bnIsProbablePrime;
        BigInteger.prototype.square = bnSquare;
        var Int128 = BigInteger;
        Int128.prototype.IsNegative = function() {
          if (this.compareTo(Int128.ZERO) == -1) return true;
          else return false;
        };
        Int128.op_Equality = function(val1, val2) {
          if (val1.compareTo(val2) == 0) return true;
          else return false;
        };
        Int128.op_Inequality = function(val1, val2) {
          if (val1.compareTo(val2) != 0) return true;
          else return false;
        };
        Int128.op_GreaterThan = function(val1, val2) {
          if (val1.compareTo(val2) > 0) return true;
          else return false;
        };
        Int128.op_LessThan = function(val1, val2) {
          if (val1.compareTo(val2) < 0) return true;
          else return false;
        };
        Int128.op_Addition = function(lhs, rhs) {
          return new Int128(lhs, void 0, void 0).add(new Int128(rhs, void 0, void 0));
        };
        Int128.op_Subtraction = function(lhs, rhs) {
          return new Int128(lhs, void 0, void 0).subtract(new Int128(rhs, void 0, void 0));
        };
        Int128.Int128Mul = function(lhs, rhs) {
          return new Int128(lhs, void 0, void 0).multiply(new Int128(rhs, void 0, void 0));
        };
        Int128.op_Division = function(lhs, rhs) {
          return lhs.divide(rhs);
        };
        Int128.prototype.ToDouble = function() {
          return parseFloat(this.toString());
        };
        var Inherit = function(ce, ce2) {
          var p;
          if (typeof Object.getOwnPropertyNames === "undefined") {
            for (p in ce2.prototype)
              if (typeof ce.prototype[p] === "undefined" || ce.prototype[p] === Object.prototype[p]) ce.prototype[p] = ce2.prototype[p];
            for (p in ce2)
              if (typeof ce[p] === "undefined") ce[p] = ce2[p];
            ce.$baseCtor = ce2;
          } else {
            var props = Object.getOwnPropertyNames(ce2.prototype);
            for (var i = 0; i < props.length; i++)
              if (typeof Object.getOwnPropertyDescriptor(ce.prototype, props[i]) === "undefined") Object.defineProperty(ce.prototype, props[i], Object.getOwnPropertyDescriptor(ce2.prototype, props[i]));
            for (p in ce2)
              if (typeof ce[p] === "undefined") ce[p] = ce2[p];
            ce.$baseCtor = ce2;
          }
        };
        ClipperLib3.Path = function() {
          return [];
        };
        ClipperLib3.Path.prototype.push = Array.prototype.push;
        ClipperLib3.Paths = function() {
          return [];
        };
        ClipperLib3.Paths.prototype.push = Array.prototype.push;
        ClipperLib3.DoublePoint = function() {
          var a = arguments;
          this.X = 0;
          this.Y = 0;
          if (a.length === 1) {
            this.X = a[0].X;
            this.Y = a[0].Y;
          } else if (a.length === 2) {
            this.X = a[0];
            this.Y = a[1];
          }
        };
        ClipperLib3.DoublePoint0 = function() {
          this.X = 0;
          this.Y = 0;
        };
        ClipperLib3.DoublePoint0.prototype = ClipperLib3.DoublePoint.prototype;
        ClipperLib3.DoublePoint1 = function(dp) {
          this.X = dp.X;
          this.Y = dp.Y;
        };
        ClipperLib3.DoublePoint1.prototype = ClipperLib3.DoublePoint.prototype;
        ClipperLib3.DoublePoint2 = function(x, y) {
          this.X = x;
          this.Y = y;
        };
        ClipperLib3.DoublePoint2.prototype = ClipperLib3.DoublePoint.prototype;
        ClipperLib3.PolyNode = function() {
          this.m_Parent = null;
          this.m_polygon = new ClipperLib3.Path();
          this.m_Index = 0;
          this.m_jointype = 0;
          this.m_endtype = 0;
          this.m_Childs = [];
          this.IsOpen = false;
        };
        ClipperLib3.PolyNode.prototype.IsHoleNode = function() {
          var result = true;
          var node = this.m_Parent;
          while (node !== null) {
            result = !result;
            node = node.m_Parent;
          }
          return result;
        };
        ClipperLib3.PolyNode.prototype.ChildCount = function() {
          return this.m_Childs.length;
        };
        ClipperLib3.PolyNode.prototype.Contour = function() {
          return this.m_polygon;
        };
        ClipperLib3.PolyNode.prototype.AddChild = function(Child) {
          var cnt = this.m_Childs.length;
          this.m_Childs.push(Child);
          Child.m_Parent = this;
          Child.m_Index = cnt;
        };
        ClipperLib3.PolyNode.prototype.GetNext = function() {
          if (this.m_Childs.length > 0)
            return this.m_Childs[0];
          else
            return this.GetNextSiblingUp();
        };
        ClipperLib3.PolyNode.prototype.GetNextSiblingUp = function() {
          if (this.m_Parent === null)
            return null;
          else if (this.m_Index === this.m_Parent.m_Childs.length - 1)
            return this.m_Parent.GetNextSiblingUp();
          else
            return this.m_Parent.m_Childs[this.m_Index + 1];
        };
        ClipperLib3.PolyNode.prototype.Childs = function() {
          return this.m_Childs;
        };
        ClipperLib3.PolyNode.prototype.Parent = function() {
          return this.m_Parent;
        };
        ClipperLib3.PolyNode.prototype.IsHole = function() {
          return this.IsHoleNode();
        };
        ClipperLib3.PolyTree = function() {
          this.m_AllPolys = [];
          ClipperLib3.PolyNode.call(this);
        };
        ClipperLib3.PolyTree.prototype.Clear = function() {
          for (var i = 0, ilen = this.m_AllPolys.length; i < ilen; i++)
            this.m_AllPolys[i] = null;
          this.m_AllPolys.length = 0;
          this.m_Childs.length = 0;
        };
        ClipperLib3.PolyTree.prototype.GetFirst = function() {
          if (this.m_Childs.length > 0)
            return this.m_Childs[0];
          else
            return null;
        };
        ClipperLib3.PolyTree.prototype.Total = function() {
          var result = this.m_AllPolys.length;
          if (result > 0 && this.m_Childs[0] !== this.m_AllPolys[0]) result--;
          return result;
        };
        Inherit(ClipperLib3.PolyTree, ClipperLib3.PolyNode);
        ClipperLib3.Math_Abs_Int64 = ClipperLib3.Math_Abs_Int32 = ClipperLib3.Math_Abs_Double = function(a) {
          return Math.abs(a);
        };
        ClipperLib3.Math_Max_Int32_Int32 = function(a, b) {
          return Math.max(a, b);
        };
        if (browser.msie || browser.opera || browser.safari) ClipperLib3.Cast_Int32 = function(a) {
          return a | 0;
        };
        else ClipperLib3.Cast_Int32 = function(a) {
          return ~~a;
        };
        if (typeof Number.toInteger === "undefined")
          Number.toInteger = null;
        if (browser.chrome) ClipperLib3.Cast_Int64 = function(a) {
          if (a < -2147483648 || a > 2147483647)
            return a < 0 ? Math.ceil(a) : Math.floor(a);
          else return ~~a;
        };
        else if (browser.firefox && typeof Number.toInteger === "function") ClipperLib3.Cast_Int64 = function(a) {
          return Number.toInteger(a);
        };
        else if (browser.msie7 || browser.msie8) ClipperLib3.Cast_Int64 = function(a) {
          return parseInt(a, 10);
        };
        else if (browser.msie) ClipperLib3.Cast_Int64 = function(a) {
          if (a < -2147483648 || a > 2147483647)
            return a < 0 ? Math.ceil(a) : Math.floor(a);
          return a | 0;
        };
        else ClipperLib3.Cast_Int64 = function(a) {
          return a < 0 ? Math.ceil(a) : Math.floor(a);
        };
        ClipperLib3.Clear = function(a) {
          a.length = 0;
        };
        ClipperLib3.PI = 3.141592653589793;
        ClipperLib3.PI2 = 2 * 3.141592653589793;
        ClipperLib3.IntPoint = function() {
          var a = arguments, alen = a.length;
          this.X = 0;
          this.Y = 0;
          if (ClipperLib3.use_xyz) {
            this.Z = 0;
            if (alen === 3) {
              this.X = a[0];
              this.Y = a[1];
              this.Z = a[2];
            } else if (alen === 2) {
              this.X = a[0];
              this.Y = a[1];
              this.Z = 0;
            } else if (alen === 1) {
              if (a[0] instanceof ClipperLib3.DoublePoint) {
                var dp = a[0];
                this.X = ClipperLib3.Clipper.Round(dp.X);
                this.Y = ClipperLib3.Clipper.Round(dp.Y);
                this.Z = 0;
              } else {
                var pt = a[0];
                if (typeof pt.Z === "undefined") pt.Z = 0;
                this.X = pt.X;
                this.Y = pt.Y;
                this.Z = pt.Z;
              }
            } else {
              this.X = 0;
              this.Y = 0;
              this.Z = 0;
            }
          } else {
            if (alen === 2) {
              this.X = a[0];
              this.Y = a[1];
            } else if (alen === 1) {
              if (a[0] instanceof ClipperLib3.DoublePoint) {
                var dp = a[0];
                this.X = ClipperLib3.Clipper.Round(dp.X);
                this.Y = ClipperLib3.Clipper.Round(dp.Y);
              } else {
                var pt = a[0];
                this.X = pt.X;
                this.Y = pt.Y;
              }
            } else {
              this.X = 0;
              this.Y = 0;
            }
          }
        };
        ClipperLib3.IntPoint.op_Equality = function(a, b) {
          return a.X === b.X && a.Y === b.Y;
        };
        ClipperLib3.IntPoint.op_Inequality = function(a, b) {
          return a.X !== b.X || a.Y !== b.Y;
        };
        ClipperLib3.IntPoint0 = function() {
          this.X = 0;
          this.Y = 0;
          if (ClipperLib3.use_xyz)
            this.Z = 0;
        };
        ClipperLib3.IntPoint0.prototype = ClipperLib3.IntPoint.prototype;
        ClipperLib3.IntPoint1 = function(pt) {
          this.X = pt.X;
          this.Y = pt.Y;
          if (ClipperLib3.use_xyz) {
            if (typeof pt.Z === "undefined") this.Z = 0;
            else this.Z = pt.Z;
          }
        };
        ClipperLib3.IntPoint1.prototype = ClipperLib3.IntPoint.prototype;
        ClipperLib3.IntPoint1dp = function(dp) {
          this.X = ClipperLib3.Clipper.Round(dp.X);
          this.Y = ClipperLib3.Clipper.Round(dp.Y);
          if (ClipperLib3.use_xyz)
            this.Z = 0;
        };
        ClipperLib3.IntPoint1dp.prototype = ClipperLib3.IntPoint.prototype;
        ClipperLib3.IntPoint2 = function(x, y, z) {
          this.X = x;
          this.Y = y;
          if (ClipperLib3.use_xyz) {
            if (typeof z === "undefined") this.Z = 0;
            else this.Z = z;
          }
        };
        ClipperLib3.IntPoint2.prototype = ClipperLib3.IntPoint.prototype;
        ClipperLib3.IntRect = function() {
          var a = arguments, alen = a.length;
          if (alen === 4) {
            this.left = a[0];
            this.top = a[1];
            this.right = a[2];
            this.bottom = a[3];
          } else if (alen === 1) {
            var ir = a[0];
            this.left = ir.left;
            this.top = ir.top;
            this.right = ir.right;
            this.bottom = ir.bottom;
          } else {
            this.left = 0;
            this.top = 0;
            this.right = 0;
            this.bottom = 0;
          }
        };
        ClipperLib3.IntRect0 = function() {
          this.left = 0;
          this.top = 0;
          this.right = 0;
          this.bottom = 0;
        };
        ClipperLib3.IntRect0.prototype = ClipperLib3.IntRect.prototype;
        ClipperLib3.IntRect1 = function(ir) {
          this.left = ir.left;
          this.top = ir.top;
          this.right = ir.right;
          this.bottom = ir.bottom;
        };
        ClipperLib3.IntRect1.prototype = ClipperLib3.IntRect.prototype;
        ClipperLib3.IntRect4 = function(l, t2, r, b) {
          this.left = l;
          this.top = t2;
          this.right = r;
          this.bottom = b;
        };
        ClipperLib3.IntRect4.prototype = ClipperLib3.IntRect.prototype;
        ClipperLib3.ClipType = {
          ctIntersection: 0,
          ctUnion: 1,
          ctDifference: 2,
          ctXor: 3
        };
        ClipperLib3.PolyType = {
          ptSubject: 0,
          ptClip: 1
        };
        ClipperLib3.PolyFillType = {
          pftEvenOdd: 0,
          pftNonZero: 1,
          pftPositive: 2,
          pftNegative: 3
        };
        ClipperLib3.JoinType = {
          jtSquare: 0,
          jtRound: 1,
          jtMiter: 2
        };
        ClipperLib3.EndType = {
          etOpenSquare: 0,
          etOpenRound: 1,
          etOpenButt: 2,
          etClosedLine: 3,
          etClosedPolygon: 4
        };
        ClipperLib3.EdgeSide = {
          esLeft: 0,
          esRight: 1
        };
        ClipperLib3.Direction = {
          dRightToLeft: 0,
          dLeftToRight: 1
        };
        ClipperLib3.TEdge = function() {
          this.Bot = new ClipperLib3.IntPoint0();
          this.Curr = new ClipperLib3.IntPoint0();
          this.Top = new ClipperLib3.IntPoint0();
          this.Delta = new ClipperLib3.IntPoint0();
          this.Dx = 0;
          this.PolyTyp = ClipperLib3.PolyType.ptSubject;
          this.Side = ClipperLib3.EdgeSide.esLeft;
          this.WindDelta = 0;
          this.WindCnt = 0;
          this.WindCnt2 = 0;
          this.OutIdx = 0;
          this.Next = null;
          this.Prev = null;
          this.NextInLML = null;
          this.NextInAEL = null;
          this.PrevInAEL = null;
          this.NextInSEL = null;
          this.PrevInSEL = null;
        };
        ClipperLib3.IntersectNode = function() {
          this.Edge1 = null;
          this.Edge2 = null;
          this.Pt = new ClipperLib3.IntPoint0();
        };
        ClipperLib3.MyIntersectNodeSort = function() {
        };
        ClipperLib3.MyIntersectNodeSort.Compare = function(node1, node2) {
          var i = node2.Pt.Y - node1.Pt.Y;
          if (i > 0) return 1;
          else if (i < 0) return -1;
          else return 0;
        };
        ClipperLib3.LocalMinima = function() {
          this.Y = 0;
          this.LeftBound = null;
          this.RightBound = null;
          this.Next = null;
        };
        ClipperLib3.Scanbeam = function() {
          this.Y = 0;
          this.Next = null;
        };
        ClipperLib3.Maxima = function() {
          this.X = 0;
          this.Next = null;
          this.Prev = null;
        };
        ClipperLib3.OutRec = function() {
          this.Idx = 0;
          this.IsHole = false;
          this.IsOpen = false;
          this.FirstLeft = null;
          this.Pts = null;
          this.BottomPt = null;
          this.PolyNode = null;
        };
        ClipperLib3.OutPt = function() {
          this.Idx = 0;
          this.Pt = new ClipperLib3.IntPoint0();
          this.Next = null;
          this.Prev = null;
        };
        ClipperLib3.Join = function() {
          this.OutPt1 = null;
          this.OutPt2 = null;
          this.OffPt = new ClipperLib3.IntPoint0();
        };
        ClipperLib3.ClipperBase = function() {
          this.m_MinimaList = null;
          this.m_CurrentLM = null;
          this.m_edges = new Array();
          this.m_UseFullRange = false;
          this.m_HasOpenPaths = false;
          this.PreserveCollinear = false;
          this.m_Scanbeam = null;
          this.m_PolyOuts = null;
          this.m_ActiveEdges = null;
        };
        ClipperLib3.ClipperBase.horizontal = -9007199254740992;
        ClipperLib3.ClipperBase.Skip = -2;
        ClipperLib3.ClipperBase.Unassigned = -1;
        ClipperLib3.ClipperBase.tolerance = 1e-20;
        ClipperLib3.ClipperBase.loRange = 47453132;
        ClipperLib3.ClipperBase.hiRange = 4503599627370495;
        ClipperLib3.ClipperBase.near_zero = function(val) {
          return val > -ClipperLib3.ClipperBase.tolerance && val < ClipperLib3.ClipperBase.tolerance;
        };
        ClipperLib3.ClipperBase.IsHorizontal = function(e) {
          return e.Delta.Y === 0;
        };
        ClipperLib3.ClipperBase.prototype.PointIsVertex = function(pt, pp) {
          var pp2 = pp;
          do {
            if (ClipperLib3.IntPoint.op_Equality(pp2.Pt, pt))
              return true;
            pp2 = pp2.Next;
          } while (pp2 !== pp);
          return false;
        };
        ClipperLib3.ClipperBase.prototype.PointOnLineSegment = function(pt, linePt1, linePt2, UseFullRange) {
          if (UseFullRange)
            return pt.X === linePt1.X && pt.Y === linePt1.Y || pt.X === linePt2.X && pt.Y === linePt2.Y || pt.X > linePt1.X === pt.X < linePt2.X && pt.Y > linePt1.Y === pt.Y < linePt2.Y && Int128.op_Equality(
              Int128.Int128Mul(pt.X - linePt1.X, linePt2.Y - linePt1.Y),
              Int128.Int128Mul(linePt2.X - linePt1.X, pt.Y - linePt1.Y)
            );
          else
            return pt.X === linePt1.X && pt.Y === linePt1.Y || pt.X === linePt2.X && pt.Y === linePt2.Y || pt.X > linePt1.X === pt.X < linePt2.X && pt.Y > linePt1.Y === pt.Y < linePt2.Y && (pt.X - linePt1.X) * (linePt2.Y - linePt1.Y) === (linePt2.X - linePt1.X) * (pt.Y - linePt1.Y);
        };
        ClipperLib3.ClipperBase.prototype.PointOnPolygon = function(pt, pp, UseFullRange) {
          var pp2 = pp;
          while (true) {
            if (this.PointOnLineSegment(pt, pp2.Pt, pp2.Next.Pt, UseFullRange))
              return true;
            pp2 = pp2.Next;
            if (pp2 === pp)
              break;
          }
          return false;
        };
        ClipperLib3.ClipperBase.prototype.SlopesEqual = ClipperLib3.ClipperBase.SlopesEqual = function() {
          var a = arguments, alen = a.length;
          var e1, e2, pt1, pt2, pt3, pt4, UseFullRange;
          if (alen === 3) {
            e1 = a[0];
            e2 = a[1];
            UseFullRange = a[2];
            if (UseFullRange)
              return Int128.op_Equality(Int128.Int128Mul(e1.Delta.Y, e2.Delta.X), Int128.Int128Mul(e1.Delta.X, e2.Delta.Y));
            else
              return ClipperLib3.Cast_Int64(e1.Delta.Y * e2.Delta.X) === ClipperLib3.Cast_Int64(e1.Delta.X * e2.Delta.Y);
          } else if (alen === 4) {
            pt1 = a[0];
            pt2 = a[1];
            pt3 = a[2];
            UseFullRange = a[3];
            if (UseFullRange)
              return Int128.op_Equality(Int128.Int128Mul(pt1.Y - pt2.Y, pt2.X - pt3.X), Int128.Int128Mul(pt1.X - pt2.X, pt2.Y - pt3.Y));
            else
              return ClipperLib3.Cast_Int64((pt1.Y - pt2.Y) * (pt2.X - pt3.X)) - ClipperLib3.Cast_Int64((pt1.X - pt2.X) * (pt2.Y - pt3.Y)) === 0;
          } else {
            pt1 = a[0];
            pt2 = a[1];
            pt3 = a[2];
            pt4 = a[3];
            UseFullRange = a[4];
            if (UseFullRange)
              return Int128.op_Equality(Int128.Int128Mul(pt1.Y - pt2.Y, pt3.X - pt4.X), Int128.Int128Mul(pt1.X - pt2.X, pt3.Y - pt4.Y));
            else
              return ClipperLib3.Cast_Int64((pt1.Y - pt2.Y) * (pt3.X - pt4.X)) - ClipperLib3.Cast_Int64((pt1.X - pt2.X) * (pt3.Y - pt4.Y)) === 0;
          }
        };
        ClipperLib3.ClipperBase.SlopesEqual3 = function(e1, e2, UseFullRange) {
          if (UseFullRange)
            return Int128.op_Equality(Int128.Int128Mul(e1.Delta.Y, e2.Delta.X), Int128.Int128Mul(e1.Delta.X, e2.Delta.Y));
          else
            return ClipperLib3.Cast_Int64(e1.Delta.Y * e2.Delta.X) === ClipperLib3.Cast_Int64(e1.Delta.X * e2.Delta.Y);
        };
        ClipperLib3.ClipperBase.SlopesEqual4 = function(pt1, pt2, pt3, UseFullRange) {
          if (UseFullRange)
            return Int128.op_Equality(Int128.Int128Mul(pt1.Y - pt2.Y, pt2.X - pt3.X), Int128.Int128Mul(pt1.X - pt2.X, pt2.Y - pt3.Y));
          else
            return ClipperLib3.Cast_Int64((pt1.Y - pt2.Y) * (pt2.X - pt3.X)) - ClipperLib3.Cast_Int64((pt1.X - pt2.X) * (pt2.Y - pt3.Y)) === 0;
        };
        ClipperLib3.ClipperBase.SlopesEqual5 = function(pt1, pt2, pt3, pt4, UseFullRange) {
          if (UseFullRange)
            return Int128.op_Equality(Int128.Int128Mul(pt1.Y - pt2.Y, pt3.X - pt4.X), Int128.Int128Mul(pt1.X - pt2.X, pt3.Y - pt4.Y));
          else
            return ClipperLib3.Cast_Int64((pt1.Y - pt2.Y) * (pt3.X - pt4.X)) - ClipperLib3.Cast_Int64((pt1.X - pt2.X) * (pt3.Y - pt4.Y)) === 0;
        };
        ClipperLib3.ClipperBase.prototype.Clear = function() {
          this.DisposeLocalMinimaList();
          for (var i = 0, ilen = this.m_edges.length; i < ilen; ++i) {
            for (var j = 0, jlen = this.m_edges[i].length; j < jlen; ++j)
              this.m_edges[i][j] = null;
            ClipperLib3.Clear(this.m_edges[i]);
          }
          ClipperLib3.Clear(this.m_edges);
          this.m_UseFullRange = false;
          this.m_HasOpenPaths = false;
        };
        ClipperLib3.ClipperBase.prototype.DisposeLocalMinimaList = function() {
          while (this.m_MinimaList !== null) {
            var tmpLm = this.m_MinimaList.Next;
            this.m_MinimaList = null;
            this.m_MinimaList = tmpLm;
          }
          this.m_CurrentLM = null;
        };
        ClipperLib3.ClipperBase.prototype.RangeTest = function(Pt, useFullRange) {
          if (useFullRange.Value) {
            if (Pt.X > ClipperLib3.ClipperBase.hiRange || Pt.Y > ClipperLib3.ClipperBase.hiRange || -Pt.X > ClipperLib3.ClipperBase.hiRange || -Pt.Y > ClipperLib3.ClipperBase.hiRange)
              ClipperLib3.Error("Coordinate outside allowed range in RangeTest().");
          } else if (Pt.X > ClipperLib3.ClipperBase.loRange || Pt.Y > ClipperLib3.ClipperBase.loRange || -Pt.X > ClipperLib3.ClipperBase.loRange || -Pt.Y > ClipperLib3.ClipperBase.loRange) {
            useFullRange.Value = true;
            this.RangeTest(Pt, useFullRange);
          }
        };
        ClipperLib3.ClipperBase.prototype.InitEdge = function(e, eNext, ePrev, pt) {
          e.Next = eNext;
          e.Prev = ePrev;
          e.Curr.X = pt.X;
          e.Curr.Y = pt.Y;
          if (ClipperLib3.use_xyz) e.Curr.Z = pt.Z;
          e.OutIdx = -1;
        };
        ClipperLib3.ClipperBase.prototype.InitEdge2 = function(e, polyType) {
          if (e.Curr.Y >= e.Next.Curr.Y) {
            e.Bot.X = e.Curr.X;
            e.Bot.Y = e.Curr.Y;
            if (ClipperLib3.use_xyz) e.Bot.Z = e.Curr.Z;
            e.Top.X = e.Next.Curr.X;
            e.Top.Y = e.Next.Curr.Y;
            if (ClipperLib3.use_xyz) e.Top.Z = e.Next.Curr.Z;
          } else {
            e.Top.X = e.Curr.X;
            e.Top.Y = e.Curr.Y;
            if (ClipperLib3.use_xyz) e.Top.Z = e.Curr.Z;
            e.Bot.X = e.Next.Curr.X;
            e.Bot.Y = e.Next.Curr.Y;
            if (ClipperLib3.use_xyz) e.Bot.Z = e.Next.Curr.Z;
          }
          this.SetDx(e);
          e.PolyTyp = polyType;
        };
        ClipperLib3.ClipperBase.prototype.FindNextLocMin = function(E) {
          var E2;
          for (; ; ) {
            while (ClipperLib3.IntPoint.op_Inequality(E.Bot, E.Prev.Bot) || ClipperLib3.IntPoint.op_Equality(E.Curr, E.Top))
              E = E.Next;
            if (E.Dx !== ClipperLib3.ClipperBase.horizontal && E.Prev.Dx !== ClipperLib3.ClipperBase.horizontal)
              break;
            while (E.Prev.Dx === ClipperLib3.ClipperBase.horizontal)
              E = E.Prev;
            E2 = E;
            while (E.Dx === ClipperLib3.ClipperBase.horizontal)
              E = E.Next;
            if (E.Top.Y === E.Prev.Bot.Y)
              continue;
            if (E2.Prev.Bot.X < E.Bot.X)
              E = E2;
            break;
          }
          return E;
        };
        ClipperLib3.ClipperBase.prototype.ProcessBound = function(E, LeftBoundIsForward) {
          var EStart;
          var Result = E;
          var Horz;
          if (Result.OutIdx === ClipperLib3.ClipperBase.Skip) {
            E = Result;
            if (LeftBoundIsForward) {
              while (E.Top.Y === E.Next.Bot.Y) E = E.Next;
              while (E !== Result && E.Dx === ClipperLib3.ClipperBase.horizontal) E = E.Prev;
            } else {
              while (E.Top.Y === E.Prev.Bot.Y) E = E.Prev;
              while (E !== Result && E.Dx === ClipperLib3.ClipperBase.horizontal) E = E.Next;
            }
            if (E === Result) {
              if (LeftBoundIsForward) Result = E.Next;
              else Result = E.Prev;
            } else {
              if (LeftBoundIsForward)
                E = Result.Next;
              else
                E = Result.Prev;
              var locMin = new ClipperLib3.LocalMinima();
              locMin.Next = null;
              locMin.Y = E.Bot.Y;
              locMin.LeftBound = null;
              locMin.RightBound = E;
              E.WindDelta = 0;
              Result = this.ProcessBound(E, LeftBoundIsForward);
              this.InsertLocalMinima(locMin);
            }
            return Result;
          }
          if (E.Dx === ClipperLib3.ClipperBase.horizontal) {
            if (LeftBoundIsForward) EStart = E.Prev;
            else EStart = E.Next;
            if (EStart.Dx === ClipperLib3.ClipperBase.horizontal) {
              if (EStart.Bot.X !== E.Bot.X && EStart.Top.X !== E.Bot.X)
                this.ReverseHorizontal(E);
            } else if (EStart.Bot.X !== E.Bot.X)
              this.ReverseHorizontal(E);
          }
          EStart = E;
          if (LeftBoundIsForward) {
            while (Result.Top.Y === Result.Next.Bot.Y && Result.Next.OutIdx !== ClipperLib3.ClipperBase.Skip)
              Result = Result.Next;
            if (Result.Dx === ClipperLib3.ClipperBase.horizontal && Result.Next.OutIdx !== ClipperLib3.ClipperBase.Skip) {
              Horz = Result;
              while (Horz.Prev.Dx === ClipperLib3.ClipperBase.horizontal)
                Horz = Horz.Prev;
              if (Horz.Prev.Top.X > Result.Next.Top.X)
                Result = Horz.Prev;
            }
            while (E !== Result) {
              E.NextInLML = E.Next;
              if (E.Dx === ClipperLib3.ClipperBase.horizontal && E !== EStart && E.Bot.X !== E.Prev.Top.X)
                this.ReverseHorizontal(E);
              E = E.Next;
            }
            if (E.Dx === ClipperLib3.ClipperBase.horizontal && E !== EStart && E.Bot.X !== E.Prev.Top.X)
              this.ReverseHorizontal(E);
            Result = Result.Next;
          } else {
            while (Result.Top.Y === Result.Prev.Bot.Y && Result.Prev.OutIdx !== ClipperLib3.ClipperBase.Skip)
              Result = Result.Prev;
            if (Result.Dx === ClipperLib3.ClipperBase.horizontal && Result.Prev.OutIdx !== ClipperLib3.ClipperBase.Skip) {
              Horz = Result;
              while (Horz.Next.Dx === ClipperLib3.ClipperBase.horizontal)
                Horz = Horz.Next;
              if (Horz.Next.Top.X === Result.Prev.Top.X || Horz.Next.Top.X > Result.Prev.Top.X) {
                Result = Horz.Next;
              }
            }
            while (E !== Result) {
              E.NextInLML = E.Prev;
              if (E.Dx === ClipperLib3.ClipperBase.horizontal && E !== EStart && E.Bot.X !== E.Next.Top.X)
                this.ReverseHorizontal(E);
              E = E.Prev;
            }
            if (E.Dx === ClipperLib3.ClipperBase.horizontal && E !== EStart && E.Bot.X !== E.Next.Top.X)
              this.ReverseHorizontal(E);
            Result = Result.Prev;
          }
          return Result;
        };
        ClipperLib3.ClipperBase.prototype.AddPath = function(pg, polyType, Closed) {
          if (ClipperLib3.use_lines) {
            if (!Closed && polyType === ClipperLib3.PolyType.ptClip)
              ClipperLib3.Error("AddPath: Open paths must be subject.");
          } else {
            if (!Closed)
              ClipperLib3.Error("AddPath: Open paths have been disabled.");
          }
          var highI = pg.length - 1;
          if (Closed)
            while (highI > 0 && ClipperLib3.IntPoint.op_Equality(pg[highI], pg[0]))
              --highI;
          while (highI > 0 && ClipperLib3.IntPoint.op_Equality(pg[highI], pg[highI - 1]))
            --highI;
          if (Closed && highI < 2 || !Closed && highI < 1)
            return false;
          var edges = new Array();
          for (var i = 0; i <= highI; i++)
            edges.push(new ClipperLib3.TEdge());
          var IsFlat = true;
          edges[1].Curr.X = pg[1].X;
          edges[1].Curr.Y = pg[1].Y;
          if (ClipperLib3.use_xyz) edges[1].Curr.Z = pg[1].Z;
          var $1 = {
            Value: this.m_UseFullRange
          };
          this.RangeTest(pg[0], $1);
          this.m_UseFullRange = $1.Value;
          $1.Value = this.m_UseFullRange;
          this.RangeTest(pg[highI], $1);
          this.m_UseFullRange = $1.Value;
          this.InitEdge(edges[0], edges[1], edges[highI], pg[0]);
          this.InitEdge(edges[highI], edges[0], edges[highI - 1], pg[highI]);
          for (var i = highI - 1; i >= 1; --i) {
            $1.Value = this.m_UseFullRange;
            this.RangeTest(pg[i], $1);
            this.m_UseFullRange = $1.Value;
            this.InitEdge(edges[i], edges[i + 1], edges[i - 1], pg[i]);
          }
          var eStart = edges[0];
          var E = eStart, eLoopStop = eStart;
          for (; ; ) {
            if (E.Curr === E.Next.Curr && (Closed || E.Next !== eStart)) {
              if (E === E.Next)
                break;
              if (E === eStart)
                eStart = E.Next;
              E = this.RemoveEdge(E);
              eLoopStop = E;
              continue;
            }
            if (E.Prev === E.Next)
              break;
            else if (Closed && ClipperLib3.ClipperBase.SlopesEqual4(E.Prev.Curr, E.Curr, E.Next.Curr, this.m_UseFullRange) && (!this.PreserveCollinear || !this.Pt2IsBetweenPt1AndPt3(E.Prev.Curr, E.Curr, E.Next.Curr))) {
              if (E === eStart)
                eStart = E.Next;
              E = this.RemoveEdge(E);
              E = E.Prev;
              eLoopStop = E;
              continue;
            }
            E = E.Next;
            if (E === eLoopStop || !Closed && E.Next === eStart) break;
          }
          if (!Closed && E === E.Next || Closed && E.Prev === E.Next)
            return false;
          if (!Closed) {
            this.m_HasOpenPaths = true;
            eStart.Prev.OutIdx = ClipperLib3.ClipperBase.Skip;
          }
          E = eStart;
          do {
            this.InitEdge2(E, polyType);
            E = E.Next;
            if (IsFlat && E.Curr.Y !== eStart.Curr.Y)
              IsFlat = false;
          } while (E !== eStart);
          if (IsFlat) {
            if (Closed)
              return false;
            E.Prev.OutIdx = ClipperLib3.ClipperBase.Skip;
            var locMin = new ClipperLib3.LocalMinima();
            locMin.Next = null;
            locMin.Y = E.Bot.Y;
            locMin.LeftBound = null;
            locMin.RightBound = E;
            locMin.RightBound.Side = ClipperLib3.EdgeSide.esRight;
            locMin.RightBound.WindDelta = 0;
            for (; ; ) {
              if (E.Bot.X !== E.Prev.Top.X) this.ReverseHorizontal(E);
              if (E.Next.OutIdx === ClipperLib3.ClipperBase.Skip) break;
              E.NextInLML = E.Next;
              E = E.Next;
            }
            this.InsertLocalMinima(locMin);
            this.m_edges.push(edges);
            return true;
          }
          this.m_edges.push(edges);
          var leftBoundIsForward;
          var EMin = null;
          if (ClipperLib3.IntPoint.op_Equality(E.Prev.Bot, E.Prev.Top))
            E = E.Next;
          for (; ; ) {
            E = this.FindNextLocMin(E);
            if (E === EMin)
              break;
            else if (EMin === null)
              EMin = E;
            var locMin = new ClipperLib3.LocalMinima();
            locMin.Next = null;
            locMin.Y = E.Bot.Y;
            if (E.Dx < E.Prev.Dx) {
              locMin.LeftBound = E.Prev;
              locMin.RightBound = E;
              leftBoundIsForward = false;
            } else {
              locMin.LeftBound = E;
              locMin.RightBound = E.Prev;
              leftBoundIsForward = true;
            }
            locMin.LeftBound.Side = ClipperLib3.EdgeSide.esLeft;
            locMin.RightBound.Side = ClipperLib3.EdgeSide.esRight;
            if (!Closed)
              locMin.LeftBound.WindDelta = 0;
            else if (locMin.LeftBound.Next === locMin.RightBound)
              locMin.LeftBound.WindDelta = -1;
            else
              locMin.LeftBound.WindDelta = 1;
            locMin.RightBound.WindDelta = -locMin.LeftBound.WindDelta;
            E = this.ProcessBound(locMin.LeftBound, leftBoundIsForward);
            if (E.OutIdx === ClipperLib3.ClipperBase.Skip)
              E = this.ProcessBound(E, leftBoundIsForward);
            var E2 = this.ProcessBound(locMin.RightBound, !leftBoundIsForward);
            if (E2.OutIdx === ClipperLib3.ClipperBase.Skip) E2 = this.ProcessBound(E2, !leftBoundIsForward);
            if (locMin.LeftBound.OutIdx === ClipperLib3.ClipperBase.Skip)
              locMin.LeftBound = null;
            else if (locMin.RightBound.OutIdx === ClipperLib3.ClipperBase.Skip)
              locMin.RightBound = null;
            this.InsertLocalMinima(locMin);
            if (!leftBoundIsForward)
              E = E2;
          }
          return true;
        };
        ClipperLib3.ClipperBase.prototype.AddPaths = function(ppg, polyType, closed) {
          var result = false;
          for (var i = 0, ilen = ppg.length; i < ilen; ++i)
            if (this.AddPath(ppg[i], polyType, closed))
              result = true;
          return result;
        };
        ClipperLib3.ClipperBase.prototype.Pt2IsBetweenPt1AndPt3 = function(pt1, pt2, pt3) {
          if (ClipperLib3.IntPoint.op_Equality(pt1, pt3) || ClipperLib3.IntPoint.op_Equality(pt1, pt2) || ClipperLib3.IntPoint.op_Equality(pt3, pt2))
            return false;
          else if (pt1.X !== pt3.X)
            return pt2.X > pt1.X === pt2.X < pt3.X;
          else
            return pt2.Y > pt1.Y === pt2.Y < pt3.Y;
        };
        ClipperLib3.ClipperBase.prototype.RemoveEdge = function(e) {
          e.Prev.Next = e.Next;
          e.Next.Prev = e.Prev;
          var result = e.Next;
          e.Prev = null;
          return result;
        };
        ClipperLib3.ClipperBase.prototype.SetDx = function(e) {
          e.Delta.X = e.Top.X - e.Bot.X;
          e.Delta.Y = e.Top.Y - e.Bot.Y;
          if (e.Delta.Y === 0) e.Dx = ClipperLib3.ClipperBase.horizontal;
          else e.Dx = e.Delta.X / e.Delta.Y;
        };
        ClipperLib3.ClipperBase.prototype.InsertLocalMinima = function(newLm) {
          if (this.m_MinimaList === null) {
            this.m_MinimaList = newLm;
          } else if (newLm.Y >= this.m_MinimaList.Y) {
            newLm.Next = this.m_MinimaList;
            this.m_MinimaList = newLm;
          } else {
            var tmpLm = this.m_MinimaList;
            while (tmpLm.Next !== null && newLm.Y < tmpLm.Next.Y)
              tmpLm = tmpLm.Next;
            newLm.Next = tmpLm.Next;
            tmpLm.Next = newLm;
          }
        };
        ClipperLib3.ClipperBase.prototype.PopLocalMinima = function(Y, current) {
          current.v = this.m_CurrentLM;
          if (this.m_CurrentLM !== null && this.m_CurrentLM.Y === Y) {
            this.m_CurrentLM = this.m_CurrentLM.Next;
            return true;
          }
          return false;
        };
        ClipperLib3.ClipperBase.prototype.ReverseHorizontal = function(e) {
          var tmp = e.Top.X;
          e.Top.X = e.Bot.X;
          e.Bot.X = tmp;
          if (ClipperLib3.use_xyz) {
            tmp = e.Top.Z;
            e.Top.Z = e.Bot.Z;
            e.Bot.Z = tmp;
          }
        };
        ClipperLib3.ClipperBase.prototype.Reset = function() {
          this.m_CurrentLM = this.m_MinimaList;
          if (this.m_CurrentLM === null)
            return;
          this.m_Scanbeam = null;
          var lm = this.m_MinimaList;
          while (lm !== null) {
            this.InsertScanbeam(lm.Y);
            var e = lm.LeftBound;
            if (e !== null) {
              e.Curr.X = e.Bot.X;
              e.Curr.Y = e.Bot.Y;
              if (ClipperLib3.use_xyz) e.Curr.Z = e.Bot.Z;
              e.OutIdx = ClipperLib3.ClipperBase.Unassigned;
            }
            e = lm.RightBound;
            if (e !== null) {
              e.Curr.X = e.Bot.X;
              e.Curr.Y = e.Bot.Y;
              if (ClipperLib3.use_xyz) e.Curr.Z = e.Bot.Z;
              e.OutIdx = ClipperLib3.ClipperBase.Unassigned;
            }
            lm = lm.Next;
          }
          this.m_ActiveEdges = null;
        };
        ClipperLib3.ClipperBase.prototype.InsertScanbeam = function(Y) {
          if (this.m_Scanbeam === null) {
            this.m_Scanbeam = new ClipperLib3.Scanbeam();
            this.m_Scanbeam.Next = null;
            this.m_Scanbeam.Y = Y;
          } else if (Y > this.m_Scanbeam.Y) {
            var newSb = new ClipperLib3.Scanbeam();
            newSb.Y = Y;
            newSb.Next = this.m_Scanbeam;
            this.m_Scanbeam = newSb;
          } else {
            var sb2 = this.m_Scanbeam;
            while (sb2.Next !== null && Y <= sb2.Next.Y) {
              sb2 = sb2.Next;
            }
            if (Y === sb2.Y) {
              return;
            }
            var newSb1 = new ClipperLib3.Scanbeam();
            newSb1.Y = Y;
            newSb1.Next = sb2.Next;
            sb2.Next = newSb1;
          }
        };
        ClipperLib3.ClipperBase.prototype.PopScanbeam = function(Y) {
          if (this.m_Scanbeam === null) {
            Y.v = 0;
            return false;
          }
          Y.v = this.m_Scanbeam.Y;
          this.m_Scanbeam = this.m_Scanbeam.Next;
          return true;
        };
        ClipperLib3.ClipperBase.prototype.LocalMinimaPending = function() {
          return this.m_CurrentLM !== null;
        };
        ClipperLib3.ClipperBase.prototype.CreateOutRec = function() {
          var result = new ClipperLib3.OutRec();
          result.Idx = ClipperLib3.ClipperBase.Unassigned;
          result.IsHole = false;
          result.IsOpen = false;
          result.FirstLeft = null;
          result.Pts = null;
          result.BottomPt = null;
          result.PolyNode = null;
          this.m_PolyOuts.push(result);
          result.Idx = this.m_PolyOuts.length - 1;
          return result;
        };
        ClipperLib3.ClipperBase.prototype.DisposeOutRec = function(index) {
          var outRec = this.m_PolyOuts[index];
          outRec.Pts = null;
          outRec = null;
          this.m_PolyOuts[index] = null;
        };
        ClipperLib3.ClipperBase.prototype.UpdateEdgeIntoAEL = function(e) {
          if (e.NextInLML === null) {
            ClipperLib3.Error("UpdateEdgeIntoAEL: invalid call");
          }
          var AelPrev = e.PrevInAEL;
          var AelNext = e.NextInAEL;
          e.NextInLML.OutIdx = e.OutIdx;
          if (AelPrev !== null) {
            AelPrev.NextInAEL = e.NextInLML;
          } else {
            this.m_ActiveEdges = e.NextInLML;
          }
          if (AelNext !== null) {
            AelNext.PrevInAEL = e.NextInLML;
          }
          e.NextInLML.Side = e.Side;
          e.NextInLML.WindDelta = e.WindDelta;
          e.NextInLML.WindCnt = e.WindCnt;
          e.NextInLML.WindCnt2 = e.WindCnt2;
          e = e.NextInLML;
          e.Curr.X = e.Bot.X;
          e.Curr.Y = e.Bot.Y;
          e.PrevInAEL = AelPrev;
          e.NextInAEL = AelNext;
          if (!ClipperLib3.ClipperBase.IsHorizontal(e)) {
            this.InsertScanbeam(e.Top.Y);
          }
          return e;
        };
        ClipperLib3.ClipperBase.prototype.SwapPositionsInAEL = function(edge1, edge2) {
          if (edge1.NextInAEL === edge1.PrevInAEL || edge2.NextInAEL === edge2.PrevInAEL) {
            return;
          }
          if (edge1.NextInAEL === edge2) {
            var next = edge2.NextInAEL;
            if (next !== null) {
              next.PrevInAEL = edge1;
            }
            var prev = edge1.PrevInAEL;
            if (prev !== null) {
              prev.NextInAEL = edge2;
            }
            edge2.PrevInAEL = prev;
            edge2.NextInAEL = edge1;
            edge1.PrevInAEL = edge2;
            edge1.NextInAEL = next;
          } else if (edge2.NextInAEL === edge1) {
            var next1 = edge1.NextInAEL;
            if (next1 !== null) {
              next1.PrevInAEL = edge2;
            }
            var prev1 = edge2.PrevInAEL;
            if (prev1 !== null) {
              prev1.NextInAEL = edge1;
            }
            edge1.PrevInAEL = prev1;
            edge1.NextInAEL = edge2;
            edge2.PrevInAEL = edge1;
            edge2.NextInAEL = next1;
          } else {
            var next2 = edge1.NextInAEL;
            var prev2 = edge1.PrevInAEL;
            edge1.NextInAEL = edge2.NextInAEL;
            if (edge1.NextInAEL !== null) {
              edge1.NextInAEL.PrevInAEL = edge1;
            }
            edge1.PrevInAEL = edge2.PrevInAEL;
            if (edge1.PrevInAEL !== null) {
              edge1.PrevInAEL.NextInAEL = edge1;
            }
            edge2.NextInAEL = next2;
            if (edge2.NextInAEL !== null) {
              edge2.NextInAEL.PrevInAEL = edge2;
            }
            edge2.PrevInAEL = prev2;
            if (edge2.PrevInAEL !== null) {
              edge2.PrevInAEL.NextInAEL = edge2;
            }
          }
          if (edge1.PrevInAEL === null) {
            this.m_ActiveEdges = edge1;
          } else {
            if (edge2.PrevInAEL === null) {
              this.m_ActiveEdges = edge2;
            }
          }
        };
        ClipperLib3.ClipperBase.prototype.DeleteFromAEL = function(e) {
          var AelPrev = e.PrevInAEL;
          var AelNext = e.NextInAEL;
          if (AelPrev === null && AelNext === null && e !== this.m_ActiveEdges) {
            return;
          }
          if (AelPrev !== null) {
            AelPrev.NextInAEL = AelNext;
          } else {
            this.m_ActiveEdges = AelNext;
          }
          if (AelNext !== null) {
            AelNext.PrevInAEL = AelPrev;
          }
          e.NextInAEL = null;
          e.PrevInAEL = null;
        };
        ClipperLib3.Clipper = function(InitOptions) {
          if (typeof InitOptions === "undefined") InitOptions = 0;
          this.m_PolyOuts = null;
          this.m_ClipType = ClipperLib3.ClipType.ctIntersection;
          this.m_Scanbeam = null;
          this.m_Maxima = null;
          this.m_ActiveEdges = null;
          this.m_SortedEdges = null;
          this.m_IntersectList = null;
          this.m_IntersectNodeComparer = null;
          this.m_ExecuteLocked = false;
          this.m_ClipFillType = ClipperLib3.PolyFillType.pftEvenOdd;
          this.m_SubjFillType = ClipperLib3.PolyFillType.pftEvenOdd;
          this.m_Joins = null;
          this.m_GhostJoins = null;
          this.m_UsingPolyTree = false;
          this.ReverseSolution = false;
          this.StrictlySimple = false;
          ClipperLib3.ClipperBase.call(this);
          this.m_Scanbeam = null;
          this.m_Maxima = null;
          this.m_ActiveEdges = null;
          this.m_SortedEdges = null;
          this.m_IntersectList = new Array();
          this.m_IntersectNodeComparer = ClipperLib3.MyIntersectNodeSort.Compare;
          this.m_ExecuteLocked = false;
          this.m_UsingPolyTree = false;
          this.m_PolyOuts = new Array();
          this.m_Joins = new Array();
          this.m_GhostJoins = new Array();
          this.ReverseSolution = (1 & InitOptions) !== 0;
          this.StrictlySimple = (2 & InitOptions) !== 0;
          this.PreserveCollinear = (4 & InitOptions) !== 0;
          if (ClipperLib3.use_xyz) {
            this.ZFillFunction = null;
          }
        };
        ClipperLib3.Clipper.ioReverseSolution = 1;
        ClipperLib3.Clipper.ioStrictlySimple = 2;
        ClipperLib3.Clipper.ioPreserveCollinear = 4;
        ClipperLib3.Clipper.prototype.Clear = function() {
          if (this.m_edges.length === 0)
            return;
          this.DisposeAllPolyPts();
          ClipperLib3.ClipperBase.prototype.Clear.call(this);
        };
        ClipperLib3.Clipper.prototype.InsertMaxima = function(X) {
          var newMax = new ClipperLib3.Maxima();
          newMax.X = X;
          if (this.m_Maxima === null) {
            this.m_Maxima = newMax;
            this.m_Maxima.Next = null;
            this.m_Maxima.Prev = null;
          } else if (X < this.m_Maxima.X) {
            newMax.Next = this.m_Maxima;
            newMax.Prev = null;
            this.m_Maxima = newMax;
          } else {
            var m = this.m_Maxima;
            while (m.Next !== null && X >= m.Next.X) {
              m = m.Next;
            }
            if (X === m.X) {
              return;
            }
            newMax.Next = m.Next;
            newMax.Prev = m;
            if (m.Next !== null) {
              m.Next.Prev = newMax;
            }
            m.Next = newMax;
          }
        };
        ClipperLib3.Clipper.prototype.Execute = function() {
          var a = arguments, alen = a.length, ispolytree = a[1] instanceof ClipperLib3.PolyTree;
          if (alen === 4 && !ispolytree) {
            var clipType = a[0], solution = a[1], subjFillType = a[2], clipFillType = a[3];
            if (this.m_ExecuteLocked)
              return false;
            if (this.m_HasOpenPaths)
              ClipperLib3.Error("Error: PolyTree struct is needed for open path clipping.");
            this.m_ExecuteLocked = true;
            ClipperLib3.Clear(solution);
            this.m_SubjFillType = subjFillType;
            this.m_ClipFillType = clipFillType;
            this.m_ClipType = clipType;
            this.m_UsingPolyTree = false;
            try {
              var succeeded = this.ExecuteInternal();
              if (succeeded) this.BuildResult(solution);
            } finally {
              this.DisposeAllPolyPts();
              this.m_ExecuteLocked = false;
            }
            return succeeded;
          } else if (alen === 4 && ispolytree) {
            var clipType = a[0], polytree = a[1], subjFillType = a[2], clipFillType = a[3];
            if (this.m_ExecuteLocked)
              return false;
            this.m_ExecuteLocked = true;
            this.m_SubjFillType = subjFillType;
            this.m_ClipFillType = clipFillType;
            this.m_ClipType = clipType;
            this.m_UsingPolyTree = true;
            try {
              var succeeded = this.ExecuteInternal();
              if (succeeded) this.BuildResult2(polytree);
            } finally {
              this.DisposeAllPolyPts();
              this.m_ExecuteLocked = false;
            }
            return succeeded;
          } else if (alen === 2 && !ispolytree) {
            var clipType = a[0], solution = a[1];
            return this.Execute(clipType, solution, ClipperLib3.PolyFillType.pftEvenOdd, ClipperLib3.PolyFillType.pftEvenOdd);
          } else if (alen === 2 && ispolytree) {
            var clipType = a[0], polytree = a[1];
            return this.Execute(clipType, polytree, ClipperLib3.PolyFillType.pftEvenOdd, ClipperLib3.PolyFillType.pftEvenOdd);
          }
        };
        ClipperLib3.Clipper.prototype.FixHoleLinkage = function(outRec) {
          if (outRec.FirstLeft === null || outRec.IsHole !== outRec.FirstLeft.IsHole && outRec.FirstLeft.Pts !== null)
            return;
          var orfl = outRec.FirstLeft;
          while (orfl !== null && (orfl.IsHole === outRec.IsHole || orfl.Pts === null))
            orfl = orfl.FirstLeft;
          outRec.FirstLeft = orfl;
        };
        ClipperLib3.Clipper.prototype.ExecuteInternal = function() {
          try {
            this.Reset();
            this.m_SortedEdges = null;
            this.m_Maxima = null;
            var botY = {}, topY = {};
            if (!this.PopScanbeam(botY)) {
              return false;
            }
            this.InsertLocalMinimaIntoAEL(botY.v);
            while (this.PopScanbeam(topY) || this.LocalMinimaPending()) {
              this.ProcessHorizontals();
              this.m_GhostJoins.length = 0;
              if (!this.ProcessIntersections(topY.v)) {
                return false;
              }
              this.ProcessEdgesAtTopOfScanbeam(topY.v);
              botY.v = topY.v;
              this.InsertLocalMinimaIntoAEL(botY.v);
            }
            var outRec, i, ilen;
            for (i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
              outRec = this.m_PolyOuts[i];
              if (outRec.Pts === null || outRec.IsOpen) continue;
              if ((outRec.IsHole ^ this.ReverseSolution) == this.Area$1(outRec) > 0)
                this.ReversePolyPtLinks(outRec.Pts);
            }
            this.JoinCommonEdges();
            for (i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
              outRec = this.m_PolyOuts[i];
              if (outRec.Pts === null)
                continue;
              else if (outRec.IsOpen)
                this.FixupOutPolyline(outRec);
              else
                this.FixupOutPolygon(outRec);
            }
            if (this.StrictlySimple) this.DoSimplePolygons();
            return true;
          } finally {
            this.m_Joins.length = 0;
            this.m_GhostJoins.length = 0;
          }
        };
        ClipperLib3.Clipper.prototype.DisposeAllPolyPts = function() {
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; ++i)
            this.DisposeOutRec(i);
          ClipperLib3.Clear(this.m_PolyOuts);
        };
        ClipperLib3.Clipper.prototype.AddJoin = function(Op1, Op2, OffPt) {
          var j = new ClipperLib3.Join();
          j.OutPt1 = Op1;
          j.OutPt2 = Op2;
          j.OffPt.X = OffPt.X;
          j.OffPt.Y = OffPt.Y;
          if (ClipperLib3.use_xyz) j.OffPt.Z = OffPt.Z;
          this.m_Joins.push(j);
        };
        ClipperLib3.Clipper.prototype.AddGhostJoin = function(Op, OffPt) {
          var j = new ClipperLib3.Join();
          j.OutPt1 = Op;
          j.OffPt.X = OffPt.X;
          j.OffPt.Y = OffPt.Y;
          if (ClipperLib3.use_xyz) j.OffPt.Z = OffPt.Z;
          this.m_GhostJoins.push(j);
        };
        ClipperLib3.Clipper.prototype.SetZ = function(pt, e1, e2) {
          if (this.ZFillFunction !== null) {
            if (pt.Z !== 0 || this.ZFillFunction === null) return;
            else if (ClipperLib3.IntPoint.op_Equality(pt, e1.Bot)) pt.Z = e1.Bot.Z;
            else if (ClipperLib3.IntPoint.op_Equality(pt, e1.Top)) pt.Z = e1.Top.Z;
            else if (ClipperLib3.IntPoint.op_Equality(pt, e2.Bot)) pt.Z = e2.Bot.Z;
            else if (ClipperLib3.IntPoint.op_Equality(pt, e2.Top)) pt.Z = e2.Top.Z;
            else this.ZFillFunction(e1.Bot, e1.Top, e2.Bot, e2.Top, pt);
          }
        };
        ClipperLib3.Clipper.prototype.InsertLocalMinimaIntoAEL = function(botY) {
          var lm = {};
          var lb;
          var rb;
          while (this.PopLocalMinima(botY, lm)) {
            lb = lm.v.LeftBound;
            rb = lm.v.RightBound;
            var Op1 = null;
            if (lb === null) {
              this.InsertEdgeIntoAEL(rb, null);
              this.SetWindingCount(rb);
              if (this.IsContributing(rb))
                Op1 = this.AddOutPt(rb, rb.Bot);
            } else if (rb === null) {
              this.InsertEdgeIntoAEL(lb, null);
              this.SetWindingCount(lb);
              if (this.IsContributing(lb))
                Op1 = this.AddOutPt(lb, lb.Bot);
              this.InsertScanbeam(lb.Top.Y);
            } else {
              this.InsertEdgeIntoAEL(lb, null);
              this.InsertEdgeIntoAEL(rb, lb);
              this.SetWindingCount(lb);
              rb.WindCnt = lb.WindCnt;
              rb.WindCnt2 = lb.WindCnt2;
              if (this.IsContributing(lb))
                Op1 = this.AddLocalMinPoly(lb, rb, lb.Bot);
              this.InsertScanbeam(lb.Top.Y);
            }
            if (rb !== null) {
              if (ClipperLib3.ClipperBase.IsHorizontal(rb)) {
                if (rb.NextInLML !== null) {
                  this.InsertScanbeam(rb.NextInLML.Top.Y);
                }
                this.AddEdgeToSEL(rb);
              } else {
                this.InsertScanbeam(rb.Top.Y);
              }
            }
            if (lb === null || rb === null) continue;
            if (Op1 !== null && ClipperLib3.ClipperBase.IsHorizontal(rb) && this.m_GhostJoins.length > 0 && rb.WindDelta !== 0) {
              for (var i = 0, ilen = this.m_GhostJoins.length; i < ilen; i++) {
                var j = this.m_GhostJoins[i];
                if (this.HorzSegmentsOverlap(j.OutPt1.Pt.X, j.OffPt.X, rb.Bot.X, rb.Top.X))
                  this.AddJoin(j.OutPt1, Op1, j.OffPt);
              }
            }
            if (lb.OutIdx >= 0 && lb.PrevInAEL !== null && lb.PrevInAEL.Curr.X === lb.Bot.X && lb.PrevInAEL.OutIdx >= 0 && ClipperLib3.ClipperBase.SlopesEqual5(lb.PrevInAEL.Curr, lb.PrevInAEL.Top, lb.Curr, lb.Top, this.m_UseFullRange) && lb.WindDelta !== 0 && lb.PrevInAEL.WindDelta !== 0) {
              var Op2 = this.AddOutPt(lb.PrevInAEL, lb.Bot);
              this.AddJoin(Op1, Op2, lb.Top);
            }
            if (lb.NextInAEL !== rb) {
              if (rb.OutIdx >= 0 && rb.PrevInAEL.OutIdx >= 0 && ClipperLib3.ClipperBase.SlopesEqual5(rb.PrevInAEL.Curr, rb.PrevInAEL.Top, rb.Curr, rb.Top, this.m_UseFullRange) && rb.WindDelta !== 0 && rb.PrevInAEL.WindDelta !== 0) {
                var Op2 = this.AddOutPt(rb.PrevInAEL, rb.Bot);
                this.AddJoin(Op1, Op2, rb.Top);
              }
              var e = lb.NextInAEL;
              if (e !== null)
                while (e !== rb) {
                  this.IntersectEdges(rb, e, lb.Curr);
                  e = e.NextInAEL;
                }
            }
          }
        };
        ClipperLib3.Clipper.prototype.InsertEdgeIntoAEL = function(edge, startEdge) {
          if (this.m_ActiveEdges === null) {
            edge.PrevInAEL = null;
            edge.NextInAEL = null;
            this.m_ActiveEdges = edge;
          } else if (startEdge === null && this.E2InsertsBeforeE1(this.m_ActiveEdges, edge)) {
            edge.PrevInAEL = null;
            edge.NextInAEL = this.m_ActiveEdges;
            this.m_ActiveEdges.PrevInAEL = edge;
            this.m_ActiveEdges = edge;
          } else {
            if (startEdge === null)
              startEdge = this.m_ActiveEdges;
            while (startEdge.NextInAEL !== null && !this.E2InsertsBeforeE1(startEdge.NextInAEL, edge))
              startEdge = startEdge.NextInAEL;
            edge.NextInAEL = startEdge.NextInAEL;
            if (startEdge.NextInAEL !== null)
              startEdge.NextInAEL.PrevInAEL = edge;
            edge.PrevInAEL = startEdge;
            startEdge.NextInAEL = edge;
          }
        };
        ClipperLib3.Clipper.prototype.E2InsertsBeforeE1 = function(e1, e2) {
          if (e2.Curr.X === e1.Curr.X) {
            if (e2.Top.Y > e1.Top.Y)
              return e2.Top.X < ClipperLib3.Clipper.TopX(e1, e2.Top.Y);
            else
              return e1.Top.X > ClipperLib3.Clipper.TopX(e2, e1.Top.Y);
          } else
            return e2.Curr.X < e1.Curr.X;
        };
        ClipperLib3.Clipper.prototype.IsEvenOddFillType = function(edge) {
          if (edge.PolyTyp === ClipperLib3.PolyType.ptSubject)
            return this.m_SubjFillType === ClipperLib3.PolyFillType.pftEvenOdd;
          else
            return this.m_ClipFillType === ClipperLib3.PolyFillType.pftEvenOdd;
        };
        ClipperLib3.Clipper.prototype.IsEvenOddAltFillType = function(edge) {
          if (edge.PolyTyp === ClipperLib3.PolyType.ptSubject)
            return this.m_ClipFillType === ClipperLib3.PolyFillType.pftEvenOdd;
          else
            return this.m_SubjFillType === ClipperLib3.PolyFillType.pftEvenOdd;
        };
        ClipperLib3.Clipper.prototype.IsContributing = function(edge) {
          var pft, pft2;
          if (edge.PolyTyp === ClipperLib3.PolyType.ptSubject) {
            pft = this.m_SubjFillType;
            pft2 = this.m_ClipFillType;
          } else {
            pft = this.m_ClipFillType;
            pft2 = this.m_SubjFillType;
          }
          switch (pft) {
            case ClipperLib3.PolyFillType.pftEvenOdd:
              if (edge.WindDelta === 0 && edge.WindCnt !== 1)
                return false;
              break;
            case ClipperLib3.PolyFillType.pftNonZero:
              if (Math.abs(edge.WindCnt) !== 1)
                return false;
              break;
            case ClipperLib3.PolyFillType.pftPositive:
              if (edge.WindCnt !== 1)
                return false;
              break;
            default:
              if (edge.WindCnt !== -1)
                return false;
              break;
          }
          switch (this.m_ClipType) {
            case ClipperLib3.ClipType.ctIntersection:
              switch (pft2) {
                case ClipperLib3.PolyFillType.pftEvenOdd:
                case ClipperLib3.PolyFillType.pftNonZero:
                  return edge.WindCnt2 !== 0;
                case ClipperLib3.PolyFillType.pftPositive:
                  return edge.WindCnt2 > 0;
                default:
                  return edge.WindCnt2 < 0;
              }
            case ClipperLib3.ClipType.ctUnion:
              switch (pft2) {
                case ClipperLib3.PolyFillType.pftEvenOdd:
                case ClipperLib3.PolyFillType.pftNonZero:
                  return edge.WindCnt2 === 0;
                case ClipperLib3.PolyFillType.pftPositive:
                  return edge.WindCnt2 <= 0;
                default:
                  return edge.WindCnt2 >= 0;
              }
            case ClipperLib3.ClipType.ctDifference:
              if (edge.PolyTyp === ClipperLib3.PolyType.ptSubject)
                switch (pft2) {
                  case ClipperLib3.PolyFillType.pftEvenOdd:
                  case ClipperLib3.PolyFillType.pftNonZero:
                    return edge.WindCnt2 === 0;
                  case ClipperLib3.PolyFillType.pftPositive:
                    return edge.WindCnt2 <= 0;
                  default:
                    return edge.WindCnt2 >= 0;
                }
              else
                switch (pft2) {
                  case ClipperLib3.PolyFillType.pftEvenOdd:
                  case ClipperLib3.PolyFillType.pftNonZero:
                    return edge.WindCnt2 !== 0;
                  case ClipperLib3.PolyFillType.pftPositive:
                    return edge.WindCnt2 > 0;
                  default:
                    return edge.WindCnt2 < 0;
                }
            case ClipperLib3.ClipType.ctXor:
              if (edge.WindDelta === 0)
                switch (pft2) {
                  case ClipperLib3.PolyFillType.pftEvenOdd:
                  case ClipperLib3.PolyFillType.pftNonZero:
                    return edge.WindCnt2 === 0;
                  case ClipperLib3.PolyFillType.pftPositive:
                    return edge.WindCnt2 <= 0;
                  default:
                    return edge.WindCnt2 >= 0;
                }
              else
                return true;
          }
          return true;
        };
        ClipperLib3.Clipper.prototype.SetWindingCount = function(edge) {
          var e = edge.PrevInAEL;
          while (e !== null && (e.PolyTyp !== edge.PolyTyp || e.WindDelta === 0))
            e = e.PrevInAEL;
          if (e === null) {
            var pft = edge.PolyTyp === ClipperLib3.PolyType.ptSubject ? this.m_SubjFillType : this.m_ClipFillType;
            if (edge.WindDelta === 0) {
              edge.WindCnt = pft === ClipperLib3.PolyFillType.pftNegative ? -1 : 1;
            } else {
              edge.WindCnt = edge.WindDelta;
            }
            edge.WindCnt2 = 0;
            e = this.m_ActiveEdges;
          } else if (edge.WindDelta === 0 && this.m_ClipType !== ClipperLib3.ClipType.ctUnion) {
            edge.WindCnt = 1;
            edge.WindCnt2 = e.WindCnt2;
            e = e.NextInAEL;
          } else if (this.IsEvenOddFillType(edge)) {
            if (edge.WindDelta === 0) {
              var Inside = true;
              var e2 = e.PrevInAEL;
              while (e2 !== null) {
                if (e2.PolyTyp === e.PolyTyp && e2.WindDelta !== 0)
                  Inside = !Inside;
                e2 = e2.PrevInAEL;
              }
              edge.WindCnt = Inside ? 0 : 1;
            } else {
              edge.WindCnt = edge.WindDelta;
            }
            edge.WindCnt2 = e.WindCnt2;
            e = e.NextInAEL;
          } else {
            if (e.WindCnt * e.WindDelta < 0) {
              if (Math.abs(e.WindCnt) > 1) {
                if (e.WindDelta * edge.WindDelta < 0)
                  edge.WindCnt = e.WindCnt;
                else
                  edge.WindCnt = e.WindCnt + edge.WindDelta;
              } else
                edge.WindCnt = edge.WindDelta === 0 ? 1 : edge.WindDelta;
            } else {
              if (edge.WindDelta === 0)
                edge.WindCnt = e.WindCnt < 0 ? e.WindCnt - 1 : e.WindCnt + 1;
              else if (e.WindDelta * edge.WindDelta < 0)
                edge.WindCnt = e.WindCnt;
              else
                edge.WindCnt = e.WindCnt + edge.WindDelta;
            }
            edge.WindCnt2 = e.WindCnt2;
            e = e.NextInAEL;
          }
          if (this.IsEvenOddAltFillType(edge)) {
            while (e !== edge) {
              if (e.WindDelta !== 0)
                edge.WindCnt2 = edge.WindCnt2 === 0 ? 1 : 0;
              e = e.NextInAEL;
            }
          } else {
            while (e !== edge) {
              edge.WindCnt2 += e.WindDelta;
              e = e.NextInAEL;
            }
          }
        };
        ClipperLib3.Clipper.prototype.AddEdgeToSEL = function(edge) {
          if (this.m_SortedEdges === null) {
            this.m_SortedEdges = edge;
            edge.PrevInSEL = null;
            edge.NextInSEL = null;
          } else {
            edge.NextInSEL = this.m_SortedEdges;
            edge.PrevInSEL = null;
            this.m_SortedEdges.PrevInSEL = edge;
            this.m_SortedEdges = edge;
          }
        };
        ClipperLib3.Clipper.prototype.PopEdgeFromSEL = function(e) {
          e.v = this.m_SortedEdges;
          if (e.v === null) {
            return false;
          }
          var oldE = e.v;
          this.m_SortedEdges = e.v.NextInSEL;
          if (this.m_SortedEdges !== null) {
            this.m_SortedEdges.PrevInSEL = null;
          }
          oldE.NextInSEL = null;
          oldE.PrevInSEL = null;
          return true;
        };
        ClipperLib3.Clipper.prototype.CopyAELToSEL = function() {
          var e = this.m_ActiveEdges;
          this.m_SortedEdges = e;
          while (e !== null) {
            e.PrevInSEL = e.PrevInAEL;
            e.NextInSEL = e.NextInAEL;
            e = e.NextInAEL;
          }
        };
        ClipperLib3.Clipper.prototype.SwapPositionsInSEL = function(edge1, edge2) {
          if (edge1.NextInSEL === null && edge1.PrevInSEL === null)
            return;
          if (edge2.NextInSEL === null && edge2.PrevInSEL === null)
            return;
          if (edge1.NextInSEL === edge2) {
            var next = edge2.NextInSEL;
            if (next !== null)
              next.PrevInSEL = edge1;
            var prev = edge1.PrevInSEL;
            if (prev !== null)
              prev.NextInSEL = edge2;
            edge2.PrevInSEL = prev;
            edge2.NextInSEL = edge1;
            edge1.PrevInSEL = edge2;
            edge1.NextInSEL = next;
          } else if (edge2.NextInSEL === edge1) {
            var next = edge1.NextInSEL;
            if (next !== null)
              next.PrevInSEL = edge2;
            var prev = edge2.PrevInSEL;
            if (prev !== null)
              prev.NextInSEL = edge1;
            edge1.PrevInSEL = prev;
            edge1.NextInSEL = edge2;
            edge2.PrevInSEL = edge1;
            edge2.NextInSEL = next;
          } else {
            var next = edge1.NextInSEL;
            var prev = edge1.PrevInSEL;
            edge1.NextInSEL = edge2.NextInSEL;
            if (edge1.NextInSEL !== null)
              edge1.NextInSEL.PrevInSEL = edge1;
            edge1.PrevInSEL = edge2.PrevInSEL;
            if (edge1.PrevInSEL !== null)
              edge1.PrevInSEL.NextInSEL = edge1;
            edge2.NextInSEL = next;
            if (edge2.NextInSEL !== null)
              edge2.NextInSEL.PrevInSEL = edge2;
            edge2.PrevInSEL = prev;
            if (edge2.PrevInSEL !== null)
              edge2.PrevInSEL.NextInSEL = edge2;
          }
          if (edge1.PrevInSEL === null)
            this.m_SortedEdges = edge1;
          else if (edge2.PrevInSEL === null)
            this.m_SortedEdges = edge2;
        };
        ClipperLib3.Clipper.prototype.AddLocalMaxPoly = function(e1, e2, pt) {
          this.AddOutPt(e1, pt);
          if (e2.WindDelta === 0) this.AddOutPt(e2, pt);
          if (e1.OutIdx === e2.OutIdx) {
            e1.OutIdx = -1;
            e2.OutIdx = -1;
          } else if (e1.OutIdx < e2.OutIdx)
            this.AppendPolygon(e1, e2);
          else
            this.AppendPolygon(e2, e1);
        };
        ClipperLib3.Clipper.prototype.AddLocalMinPoly = function(e1, e2, pt) {
          var result;
          var e, prevE;
          if (ClipperLib3.ClipperBase.IsHorizontal(e2) || e1.Dx > e2.Dx) {
            result = this.AddOutPt(e1, pt);
            e2.OutIdx = e1.OutIdx;
            e1.Side = ClipperLib3.EdgeSide.esLeft;
            e2.Side = ClipperLib3.EdgeSide.esRight;
            e = e1;
            if (e.PrevInAEL === e2)
              prevE = e2.PrevInAEL;
            else
              prevE = e.PrevInAEL;
          } else {
            result = this.AddOutPt(e2, pt);
            e1.OutIdx = e2.OutIdx;
            e1.Side = ClipperLib3.EdgeSide.esRight;
            e2.Side = ClipperLib3.EdgeSide.esLeft;
            e = e2;
            if (e.PrevInAEL === e1)
              prevE = e1.PrevInAEL;
            else
              prevE = e.PrevInAEL;
          }
          if (prevE !== null && prevE.OutIdx >= 0 && prevE.Top.Y < pt.Y && e.Top.Y < pt.Y) {
            var xPrev = ClipperLib3.Clipper.TopX(prevE, pt.Y);
            var xE = ClipperLib3.Clipper.TopX(e, pt.Y);
            if (xPrev === xE && e.WindDelta !== 0 && prevE.WindDelta !== 0 && ClipperLib3.ClipperBase.SlopesEqual5(new ClipperLib3.IntPoint2(xPrev, pt.Y), prevE.Top, new ClipperLib3.IntPoint2(xE, pt.Y), e.Top, this.m_UseFullRange)) {
              var outPt = this.AddOutPt(prevE, pt);
              this.AddJoin(result, outPt, e.Top);
            }
          }
          return result;
        };
        ClipperLib3.Clipper.prototype.AddOutPt = function(e, pt) {
          if (e.OutIdx < 0) {
            var outRec = this.CreateOutRec();
            outRec.IsOpen = e.WindDelta === 0;
            var newOp = new ClipperLib3.OutPt();
            outRec.Pts = newOp;
            newOp.Idx = outRec.Idx;
            newOp.Pt.X = pt.X;
            newOp.Pt.Y = pt.Y;
            if (ClipperLib3.use_xyz) newOp.Pt.Z = pt.Z;
            newOp.Next = newOp;
            newOp.Prev = newOp;
            if (!outRec.IsOpen)
              this.SetHoleState(e, outRec);
            e.OutIdx = outRec.Idx;
            return newOp;
          } else {
            var outRec = this.m_PolyOuts[e.OutIdx];
            var op = outRec.Pts;
            var ToFront = e.Side === ClipperLib3.EdgeSide.esLeft;
            if (ToFront && ClipperLib3.IntPoint.op_Equality(pt, op.Pt))
              return op;
            else if (!ToFront && ClipperLib3.IntPoint.op_Equality(pt, op.Prev.Pt))
              return op.Prev;
            var newOp = new ClipperLib3.OutPt();
            newOp.Idx = outRec.Idx;
            newOp.Pt.X = pt.X;
            newOp.Pt.Y = pt.Y;
            if (ClipperLib3.use_xyz) newOp.Pt.Z = pt.Z;
            newOp.Next = op;
            newOp.Prev = op.Prev;
            newOp.Prev.Next = newOp;
            op.Prev = newOp;
            if (ToFront)
              outRec.Pts = newOp;
            return newOp;
          }
        };
        ClipperLib3.Clipper.prototype.GetLastOutPt = function(e) {
          var outRec = this.m_PolyOuts[e.OutIdx];
          if (e.Side === ClipperLib3.EdgeSide.esLeft) {
            return outRec.Pts;
          } else {
            return outRec.Pts.Prev;
          }
        };
        ClipperLib3.Clipper.prototype.SwapPoints = function(pt1, pt2) {
          var tmp = new ClipperLib3.IntPoint1(pt1.Value);
          pt1.Value.X = pt2.Value.X;
          pt1.Value.Y = pt2.Value.Y;
          if (ClipperLib3.use_xyz) pt1.Value.Z = pt2.Value.Z;
          pt2.Value.X = tmp.X;
          pt2.Value.Y = tmp.Y;
          if (ClipperLib3.use_xyz) pt2.Value.Z = tmp.Z;
        };
        ClipperLib3.Clipper.prototype.HorzSegmentsOverlap = function(seg1a, seg1b, seg2a, seg2b) {
          var tmp;
          if (seg1a > seg1b) {
            tmp = seg1a;
            seg1a = seg1b;
            seg1b = tmp;
          }
          if (seg2a > seg2b) {
            tmp = seg2a;
            seg2a = seg2b;
            seg2b = tmp;
          }
          return seg1a < seg2b && seg2a < seg1b;
        };
        ClipperLib3.Clipper.prototype.SetHoleState = function(e, outRec) {
          var e2 = e.PrevInAEL;
          var eTmp = null;
          while (e2 !== null) {
            if (e2.OutIdx >= 0 && e2.WindDelta !== 0) {
              if (eTmp === null)
                eTmp = e2;
              else if (eTmp.OutIdx === e2.OutIdx)
                eTmp = null;
            }
            e2 = e2.PrevInAEL;
          }
          if (eTmp === null) {
            outRec.FirstLeft = null;
            outRec.IsHole = false;
          } else {
            outRec.FirstLeft = this.m_PolyOuts[eTmp.OutIdx];
            outRec.IsHole = !outRec.FirstLeft.IsHole;
          }
        };
        ClipperLib3.Clipper.prototype.GetDx = function(pt1, pt2) {
          if (pt1.Y === pt2.Y)
            return ClipperLib3.ClipperBase.horizontal;
          else
            return (pt2.X - pt1.X) / (pt2.Y - pt1.Y);
        };
        ClipperLib3.Clipper.prototype.FirstIsBottomPt = function(btmPt1, btmPt2) {
          var p = btmPt1.Prev;
          while (ClipperLib3.IntPoint.op_Equality(p.Pt, btmPt1.Pt) && p !== btmPt1)
            p = p.Prev;
          var dx1p = Math.abs(this.GetDx(btmPt1.Pt, p.Pt));
          p = btmPt1.Next;
          while (ClipperLib3.IntPoint.op_Equality(p.Pt, btmPt1.Pt) && p !== btmPt1)
            p = p.Next;
          var dx1n = Math.abs(this.GetDx(btmPt1.Pt, p.Pt));
          p = btmPt2.Prev;
          while (ClipperLib3.IntPoint.op_Equality(p.Pt, btmPt2.Pt) && p !== btmPt2)
            p = p.Prev;
          var dx2p = Math.abs(this.GetDx(btmPt2.Pt, p.Pt));
          p = btmPt2.Next;
          while (ClipperLib3.IntPoint.op_Equality(p.Pt, btmPt2.Pt) && p !== btmPt2)
            p = p.Next;
          var dx2n = Math.abs(this.GetDx(btmPt2.Pt, p.Pt));
          if (Math.max(dx1p, dx1n) === Math.max(dx2p, dx2n) && Math.min(dx1p, dx1n) === Math.min(dx2p, dx2n)) {
            return this.Area(btmPt1) > 0;
          } else {
            return dx1p >= dx2p && dx1p >= dx2n || dx1n >= dx2p && dx1n >= dx2n;
          }
        };
        ClipperLib3.Clipper.prototype.GetBottomPt = function(pp) {
          var dups = null;
          var p = pp.Next;
          while (p !== pp) {
            if (p.Pt.Y > pp.Pt.Y) {
              pp = p;
              dups = null;
            } else if (p.Pt.Y === pp.Pt.Y && p.Pt.X <= pp.Pt.X) {
              if (p.Pt.X < pp.Pt.X) {
                dups = null;
                pp = p;
              } else {
                if (p.Next !== pp && p.Prev !== pp)
                  dups = p;
              }
            }
            p = p.Next;
          }
          if (dups !== null) {
            while (dups !== p) {
              if (!this.FirstIsBottomPt(p, dups))
                pp = dups;
              dups = dups.Next;
              while (ClipperLib3.IntPoint.op_Inequality(dups.Pt, pp.Pt))
                dups = dups.Next;
            }
          }
          return pp;
        };
        ClipperLib3.Clipper.prototype.GetLowermostRec = function(outRec1, outRec2) {
          if (outRec1.BottomPt === null)
            outRec1.BottomPt = this.GetBottomPt(outRec1.Pts);
          if (outRec2.BottomPt === null)
            outRec2.BottomPt = this.GetBottomPt(outRec2.Pts);
          var bPt1 = outRec1.BottomPt;
          var bPt2 = outRec2.BottomPt;
          if (bPt1.Pt.Y > bPt2.Pt.Y)
            return outRec1;
          else if (bPt1.Pt.Y < bPt2.Pt.Y)
            return outRec2;
          else if (bPt1.Pt.X < bPt2.Pt.X)
            return outRec1;
          else if (bPt1.Pt.X > bPt2.Pt.X)
            return outRec2;
          else if (bPt1.Next === bPt1)
            return outRec2;
          else if (bPt2.Next === bPt2)
            return outRec1;
          else if (this.FirstIsBottomPt(bPt1, bPt2))
            return outRec1;
          else
            return outRec2;
        };
        ClipperLib3.Clipper.prototype.OutRec1RightOfOutRec2 = function(outRec1, outRec2) {
          do {
            outRec1 = outRec1.FirstLeft;
            if (outRec1 === outRec2)
              return true;
          } while (outRec1 !== null);
          return false;
        };
        ClipperLib3.Clipper.prototype.GetOutRec = function(idx) {
          var outrec = this.m_PolyOuts[idx];
          while (outrec !== this.m_PolyOuts[outrec.Idx])
            outrec = this.m_PolyOuts[outrec.Idx];
          return outrec;
        };
        ClipperLib3.Clipper.prototype.AppendPolygon = function(e1, e2) {
          var outRec1 = this.m_PolyOuts[e1.OutIdx];
          var outRec2 = this.m_PolyOuts[e2.OutIdx];
          var holeStateRec;
          if (this.OutRec1RightOfOutRec2(outRec1, outRec2))
            holeStateRec = outRec2;
          else if (this.OutRec1RightOfOutRec2(outRec2, outRec1))
            holeStateRec = outRec1;
          else
            holeStateRec = this.GetLowermostRec(outRec1, outRec2);
          var p1_lft = outRec1.Pts;
          var p1_rt = p1_lft.Prev;
          var p2_lft = outRec2.Pts;
          var p2_rt = p2_lft.Prev;
          if (e1.Side === ClipperLib3.EdgeSide.esLeft) {
            if (e2.Side === ClipperLib3.EdgeSide.esLeft) {
              this.ReversePolyPtLinks(p2_lft);
              p2_lft.Next = p1_lft;
              p1_lft.Prev = p2_lft;
              p1_rt.Next = p2_rt;
              p2_rt.Prev = p1_rt;
              outRec1.Pts = p2_rt;
            } else {
              p2_rt.Next = p1_lft;
              p1_lft.Prev = p2_rt;
              p2_lft.Prev = p1_rt;
              p1_rt.Next = p2_lft;
              outRec1.Pts = p2_lft;
            }
          } else {
            if (e2.Side === ClipperLib3.EdgeSide.esRight) {
              this.ReversePolyPtLinks(p2_lft);
              p1_rt.Next = p2_rt;
              p2_rt.Prev = p1_rt;
              p2_lft.Next = p1_lft;
              p1_lft.Prev = p2_lft;
            } else {
              p1_rt.Next = p2_lft;
              p2_lft.Prev = p1_rt;
              p1_lft.Prev = p2_rt;
              p2_rt.Next = p1_lft;
            }
          }
          outRec1.BottomPt = null;
          if (holeStateRec === outRec2) {
            if (outRec2.FirstLeft !== outRec1)
              outRec1.FirstLeft = outRec2.FirstLeft;
            outRec1.IsHole = outRec2.IsHole;
          }
          outRec2.Pts = null;
          outRec2.BottomPt = null;
          outRec2.FirstLeft = outRec1;
          var OKIdx = e1.OutIdx;
          var ObsoleteIdx = e2.OutIdx;
          e1.OutIdx = -1;
          e2.OutIdx = -1;
          var e = this.m_ActiveEdges;
          while (e !== null) {
            if (e.OutIdx === ObsoleteIdx) {
              e.OutIdx = OKIdx;
              e.Side = e1.Side;
              break;
            }
            e = e.NextInAEL;
          }
          outRec2.Idx = outRec1.Idx;
        };
        ClipperLib3.Clipper.prototype.ReversePolyPtLinks = function(pp) {
          if (pp === null)
            return;
          var pp1;
          var pp2;
          pp1 = pp;
          do {
            pp2 = pp1.Next;
            pp1.Next = pp1.Prev;
            pp1.Prev = pp2;
            pp1 = pp2;
          } while (pp1 !== pp);
        };
        ClipperLib3.Clipper.SwapSides = function(edge1, edge2) {
          var side = edge1.Side;
          edge1.Side = edge2.Side;
          edge2.Side = side;
        };
        ClipperLib3.Clipper.SwapPolyIndexes = function(edge1, edge2) {
          var outIdx = edge1.OutIdx;
          edge1.OutIdx = edge2.OutIdx;
          edge2.OutIdx = outIdx;
        };
        ClipperLib3.Clipper.prototype.IntersectEdges = function(e1, e2, pt) {
          var e1Contributing = e1.OutIdx >= 0;
          var e2Contributing = e2.OutIdx >= 0;
          if (ClipperLib3.use_xyz)
            this.SetZ(pt, e1, e2);
          if (ClipperLib3.use_lines) {
            if (e1.WindDelta === 0 || e2.WindDelta === 0) {
              if (e1.WindDelta === 0 && e2.WindDelta === 0) return;
              else if (e1.PolyTyp === e2.PolyTyp && e1.WindDelta !== e2.WindDelta && this.m_ClipType === ClipperLib3.ClipType.ctUnion) {
                if (e1.WindDelta === 0) {
                  if (e2Contributing) {
                    this.AddOutPt(e1, pt);
                    if (e1Contributing)
                      e1.OutIdx = -1;
                  }
                } else {
                  if (e1Contributing) {
                    this.AddOutPt(e2, pt);
                    if (e2Contributing)
                      e2.OutIdx = -1;
                  }
                }
              } else if (e1.PolyTyp !== e2.PolyTyp) {
                if (e1.WindDelta === 0 && Math.abs(e2.WindCnt) === 1 && (this.m_ClipType !== ClipperLib3.ClipType.ctUnion || e2.WindCnt2 === 0)) {
                  this.AddOutPt(e1, pt);
                  if (e1Contributing)
                    e1.OutIdx = -1;
                } else if (e2.WindDelta === 0 && Math.abs(e1.WindCnt) === 1 && (this.m_ClipType !== ClipperLib3.ClipType.ctUnion || e1.WindCnt2 === 0)) {
                  this.AddOutPt(e2, pt);
                  if (e2Contributing)
                    e2.OutIdx = -1;
                }
              }
              return;
            }
          }
          if (e1.PolyTyp === e2.PolyTyp) {
            if (this.IsEvenOddFillType(e1)) {
              var oldE1WindCnt = e1.WindCnt;
              e1.WindCnt = e2.WindCnt;
              e2.WindCnt = oldE1WindCnt;
            } else {
              if (e1.WindCnt + e2.WindDelta === 0)
                e1.WindCnt = -e1.WindCnt;
              else
                e1.WindCnt += e2.WindDelta;
              if (e2.WindCnt - e1.WindDelta === 0)
                e2.WindCnt = -e2.WindCnt;
              else
                e2.WindCnt -= e1.WindDelta;
            }
          } else {
            if (!this.IsEvenOddFillType(e2))
              e1.WindCnt2 += e2.WindDelta;
            else
              e1.WindCnt2 = e1.WindCnt2 === 0 ? 1 : 0;
            if (!this.IsEvenOddFillType(e1))
              e2.WindCnt2 -= e1.WindDelta;
            else
              e2.WindCnt2 = e2.WindCnt2 === 0 ? 1 : 0;
          }
          var e1FillType, e2FillType, e1FillType2, e2FillType2;
          if (e1.PolyTyp === ClipperLib3.PolyType.ptSubject) {
            e1FillType = this.m_SubjFillType;
            e1FillType2 = this.m_ClipFillType;
          } else {
            e1FillType = this.m_ClipFillType;
            e1FillType2 = this.m_SubjFillType;
          }
          if (e2.PolyTyp === ClipperLib3.PolyType.ptSubject) {
            e2FillType = this.m_SubjFillType;
            e2FillType2 = this.m_ClipFillType;
          } else {
            e2FillType = this.m_ClipFillType;
            e2FillType2 = this.m_SubjFillType;
          }
          var e1Wc, e2Wc;
          switch (e1FillType) {
            case ClipperLib3.PolyFillType.pftPositive:
              e1Wc = e1.WindCnt;
              break;
            case ClipperLib3.PolyFillType.pftNegative:
              e1Wc = -e1.WindCnt;
              break;
            default:
              e1Wc = Math.abs(e1.WindCnt);
              break;
          }
          switch (e2FillType) {
            case ClipperLib3.PolyFillType.pftPositive:
              e2Wc = e2.WindCnt;
              break;
            case ClipperLib3.PolyFillType.pftNegative:
              e2Wc = -e2.WindCnt;
              break;
            default:
              e2Wc = Math.abs(e2.WindCnt);
              break;
          }
          if (e1Contributing && e2Contributing) {
            if (e1Wc !== 0 && e1Wc !== 1 || e2Wc !== 0 && e2Wc !== 1 || e1.PolyTyp !== e2.PolyTyp && this.m_ClipType !== ClipperLib3.ClipType.ctXor) {
              this.AddLocalMaxPoly(e1, e2, pt);
            } else {
              this.AddOutPt(e1, pt);
              this.AddOutPt(e2, pt);
              ClipperLib3.Clipper.SwapSides(e1, e2);
              ClipperLib3.Clipper.SwapPolyIndexes(e1, e2);
            }
          } else if (e1Contributing) {
            if (e2Wc === 0 || e2Wc === 1) {
              this.AddOutPt(e1, pt);
              ClipperLib3.Clipper.SwapSides(e1, e2);
              ClipperLib3.Clipper.SwapPolyIndexes(e1, e2);
            }
          } else if (e2Contributing) {
            if (e1Wc === 0 || e1Wc === 1) {
              this.AddOutPt(e2, pt);
              ClipperLib3.Clipper.SwapSides(e1, e2);
              ClipperLib3.Clipper.SwapPolyIndexes(e1, e2);
            }
          } else if ((e1Wc === 0 || e1Wc === 1) && (e2Wc === 0 || e2Wc === 1)) {
            var e1Wc2, e2Wc2;
            switch (e1FillType2) {
              case ClipperLib3.PolyFillType.pftPositive:
                e1Wc2 = e1.WindCnt2;
                break;
              case ClipperLib3.PolyFillType.pftNegative:
                e1Wc2 = -e1.WindCnt2;
                break;
              default:
                e1Wc2 = Math.abs(e1.WindCnt2);
                break;
            }
            switch (e2FillType2) {
              case ClipperLib3.PolyFillType.pftPositive:
                e2Wc2 = e2.WindCnt2;
                break;
              case ClipperLib3.PolyFillType.pftNegative:
                e2Wc2 = -e2.WindCnt2;
                break;
              default:
                e2Wc2 = Math.abs(e2.WindCnt2);
                break;
            }
            if (e1.PolyTyp !== e2.PolyTyp) {
              this.AddLocalMinPoly(e1, e2, pt);
            } else if (e1Wc === 1 && e2Wc === 1)
              switch (this.m_ClipType) {
                case ClipperLib3.ClipType.ctIntersection:
                  if (e1Wc2 > 0 && e2Wc2 > 0)
                    this.AddLocalMinPoly(e1, e2, pt);
                  break;
                case ClipperLib3.ClipType.ctUnion:
                  if (e1Wc2 <= 0 && e2Wc2 <= 0)
                    this.AddLocalMinPoly(e1, e2, pt);
                  break;
                case ClipperLib3.ClipType.ctDifference:
                  if (e1.PolyTyp === ClipperLib3.PolyType.ptClip && e1Wc2 > 0 && e2Wc2 > 0 || e1.PolyTyp === ClipperLib3.PolyType.ptSubject && e1Wc2 <= 0 && e2Wc2 <= 0)
                    this.AddLocalMinPoly(e1, e2, pt);
                  break;
                case ClipperLib3.ClipType.ctXor:
                  this.AddLocalMinPoly(e1, e2, pt);
                  break;
              }
            else
              ClipperLib3.Clipper.SwapSides(e1, e2);
          }
        };
        ClipperLib3.Clipper.prototype.DeleteFromSEL = function(e) {
          var SelPrev = e.PrevInSEL;
          var SelNext = e.NextInSEL;
          if (SelPrev === null && SelNext === null && e !== this.m_SortedEdges)
            return;
          if (SelPrev !== null)
            SelPrev.NextInSEL = SelNext;
          else
            this.m_SortedEdges = SelNext;
          if (SelNext !== null)
            SelNext.PrevInSEL = SelPrev;
          e.NextInSEL = null;
          e.PrevInSEL = null;
        };
        ClipperLib3.Clipper.prototype.ProcessHorizontals = function() {
          var horzEdge = {};
          while (this.PopEdgeFromSEL(horzEdge)) {
            this.ProcessHorizontal(horzEdge.v);
          }
        };
        ClipperLib3.Clipper.prototype.GetHorzDirection = function(HorzEdge, $var) {
          if (HorzEdge.Bot.X < HorzEdge.Top.X) {
            $var.Left = HorzEdge.Bot.X;
            $var.Right = HorzEdge.Top.X;
            $var.Dir = ClipperLib3.Direction.dLeftToRight;
          } else {
            $var.Left = HorzEdge.Top.X;
            $var.Right = HorzEdge.Bot.X;
            $var.Dir = ClipperLib3.Direction.dRightToLeft;
          }
        };
        ClipperLib3.Clipper.prototype.ProcessHorizontal = function(horzEdge) {
          var $var = {
            Dir: null,
            Left: null,
            Right: null
          };
          this.GetHorzDirection(horzEdge, $var);
          var dir = $var.Dir;
          var horzLeft = $var.Left;
          var horzRight = $var.Right;
          var IsOpen = horzEdge.WindDelta === 0;
          var eLastHorz = horzEdge, eMaxPair = null;
          while (eLastHorz.NextInLML !== null && ClipperLib3.ClipperBase.IsHorizontal(eLastHorz.NextInLML))
            eLastHorz = eLastHorz.NextInLML;
          if (eLastHorz.NextInLML === null)
            eMaxPair = this.GetMaximaPair(eLastHorz);
          var currMax = this.m_Maxima;
          if (currMax !== null) {
            if (dir === ClipperLib3.Direction.dLeftToRight) {
              while (currMax !== null && currMax.X <= horzEdge.Bot.X) {
                currMax = currMax.Next;
              }
              if (currMax !== null && currMax.X >= eLastHorz.Top.X) {
                currMax = null;
              }
            } else {
              while (currMax.Next !== null && currMax.Next.X < horzEdge.Bot.X) {
                currMax = currMax.Next;
              }
              if (currMax.X <= eLastHorz.Top.X) {
                currMax = null;
              }
            }
          }
          var op1 = null;
          for (; ; ) {
            var IsLastHorz = horzEdge === eLastHorz;
            var e = this.GetNextInAEL(horzEdge, dir);
            while (e !== null) {
              if (currMax !== null) {
                if (dir === ClipperLib3.Direction.dLeftToRight) {
                  while (currMax !== null && currMax.X < e.Curr.X) {
                    if (horzEdge.OutIdx >= 0 && !IsOpen) {
                      this.AddOutPt(horzEdge, new ClipperLib3.IntPoint2(currMax.X, horzEdge.Bot.Y));
                    }
                    currMax = currMax.Next;
                  }
                } else {
                  while (currMax !== null && currMax.X > e.Curr.X) {
                    if (horzEdge.OutIdx >= 0 && !IsOpen) {
                      this.AddOutPt(horzEdge, new ClipperLib3.IntPoint2(currMax.X, horzEdge.Bot.Y));
                    }
                    currMax = currMax.Prev;
                  }
                }
              }
              if (dir === ClipperLib3.Direction.dLeftToRight && e.Curr.X > horzRight || dir === ClipperLib3.Direction.dRightToLeft && e.Curr.X < horzLeft) {
                break;
              }
              if (e.Curr.X === horzEdge.Top.X && horzEdge.NextInLML !== null && e.Dx < horzEdge.NextInLML.Dx)
                break;
              if (horzEdge.OutIdx >= 0 && !IsOpen) {
                if (ClipperLib3.use_xyz) {
                  if (dir === ClipperLib3.Direction.dLeftToRight)
                    this.SetZ(e.Curr, horzEdge, e);
                  else this.SetZ(e.Curr, e, horzEdge);
                }
                op1 = this.AddOutPt(horzEdge, e.Curr);
                var eNextHorz = this.m_SortedEdges;
                while (eNextHorz !== null) {
                  if (eNextHorz.OutIdx >= 0 && this.HorzSegmentsOverlap(horzEdge.Bot.X, horzEdge.Top.X, eNextHorz.Bot.X, eNextHorz.Top.X)) {
                    var op2 = this.GetLastOutPt(eNextHorz);
                    this.AddJoin(op2, op1, eNextHorz.Top);
                  }
                  eNextHorz = eNextHorz.NextInSEL;
                }
                this.AddGhostJoin(op1, horzEdge.Bot);
              }
              if (e === eMaxPair && IsLastHorz) {
                if (horzEdge.OutIdx >= 0) {
                  this.AddLocalMaxPoly(horzEdge, eMaxPair, horzEdge.Top);
                }
                this.DeleteFromAEL(horzEdge);
                this.DeleteFromAEL(eMaxPair);
                return;
              }
              if (dir === ClipperLib3.Direction.dLeftToRight) {
                var Pt = new ClipperLib3.IntPoint2(e.Curr.X, horzEdge.Curr.Y);
                this.IntersectEdges(horzEdge, e, Pt);
              } else {
                var Pt = new ClipperLib3.IntPoint2(e.Curr.X, horzEdge.Curr.Y);
                this.IntersectEdges(e, horzEdge, Pt);
              }
              var eNext = this.GetNextInAEL(e, dir);
              this.SwapPositionsInAEL(horzEdge, e);
              e = eNext;
            }
            if (horzEdge.NextInLML === null || !ClipperLib3.ClipperBase.IsHorizontal(horzEdge.NextInLML)) {
              break;
            }
            horzEdge = this.UpdateEdgeIntoAEL(horzEdge);
            if (horzEdge.OutIdx >= 0) {
              this.AddOutPt(horzEdge, horzEdge.Bot);
            }
            $var = {
              Dir: dir,
              Left: horzLeft,
              Right: horzRight
            };
            this.GetHorzDirection(horzEdge, $var);
            dir = $var.Dir;
            horzLeft = $var.Left;
            horzRight = $var.Right;
          }
          if (horzEdge.OutIdx >= 0 && op1 === null) {
            op1 = this.GetLastOutPt(horzEdge);
            var eNextHorz = this.m_SortedEdges;
            while (eNextHorz !== null) {
              if (eNextHorz.OutIdx >= 0 && this.HorzSegmentsOverlap(horzEdge.Bot.X, horzEdge.Top.X, eNextHorz.Bot.X, eNextHorz.Top.X)) {
                var op2 = this.GetLastOutPt(eNextHorz);
                this.AddJoin(op2, op1, eNextHorz.Top);
              }
              eNextHorz = eNextHorz.NextInSEL;
            }
            this.AddGhostJoin(op1, horzEdge.Top);
          }
          if (horzEdge.NextInLML !== null) {
            if (horzEdge.OutIdx >= 0) {
              op1 = this.AddOutPt(horzEdge, horzEdge.Top);
              horzEdge = this.UpdateEdgeIntoAEL(horzEdge);
              if (horzEdge.WindDelta === 0) {
                return;
              }
              var ePrev = horzEdge.PrevInAEL;
              var eNext = horzEdge.NextInAEL;
              if (ePrev !== null && ePrev.Curr.X === horzEdge.Bot.X && ePrev.Curr.Y === horzEdge.Bot.Y && ePrev.WindDelta === 0 && (ePrev.OutIdx >= 0 && ePrev.Curr.Y > ePrev.Top.Y && ClipperLib3.ClipperBase.SlopesEqual3(horzEdge, ePrev, this.m_UseFullRange))) {
                var op2 = this.AddOutPt(ePrev, horzEdge.Bot);
                this.AddJoin(op1, op2, horzEdge.Top);
              } else if (eNext !== null && eNext.Curr.X === horzEdge.Bot.X && eNext.Curr.Y === horzEdge.Bot.Y && eNext.WindDelta !== 0 && eNext.OutIdx >= 0 && eNext.Curr.Y > eNext.Top.Y && ClipperLib3.ClipperBase.SlopesEqual3(horzEdge, eNext, this.m_UseFullRange)) {
                var op2 = this.AddOutPt(eNext, horzEdge.Bot);
                this.AddJoin(op1, op2, horzEdge.Top);
              }
            } else {
              horzEdge = this.UpdateEdgeIntoAEL(horzEdge);
            }
          } else {
            if (horzEdge.OutIdx >= 0) {
              this.AddOutPt(horzEdge, horzEdge.Top);
            }
            this.DeleteFromAEL(horzEdge);
          }
        };
        ClipperLib3.Clipper.prototype.GetNextInAEL = function(e, Direction) {
          return Direction === ClipperLib3.Direction.dLeftToRight ? e.NextInAEL : e.PrevInAEL;
        };
        ClipperLib3.Clipper.prototype.IsMinima = function(e) {
          return e !== null && e.Prev.NextInLML !== e && e.Next.NextInLML !== e;
        };
        ClipperLib3.Clipper.prototype.IsMaxima = function(e, Y) {
          return e !== null && e.Top.Y === Y && e.NextInLML === null;
        };
        ClipperLib3.Clipper.prototype.IsIntermediate = function(e, Y) {
          return e.Top.Y === Y && e.NextInLML !== null;
        };
        ClipperLib3.Clipper.prototype.GetMaximaPair = function(e) {
          if (ClipperLib3.IntPoint.op_Equality(e.Next.Top, e.Top) && e.Next.NextInLML === null) {
            return e.Next;
          } else {
            if (ClipperLib3.IntPoint.op_Equality(e.Prev.Top, e.Top) && e.Prev.NextInLML === null) {
              return e.Prev;
            } else {
              return null;
            }
          }
        };
        ClipperLib3.Clipper.prototype.GetMaximaPairEx = function(e) {
          var result = this.GetMaximaPair(e);
          if (result === null || result.OutIdx === ClipperLib3.ClipperBase.Skip || result.NextInAEL === result.PrevInAEL && !ClipperLib3.ClipperBase.IsHorizontal(result)) {
            return null;
          }
          return result;
        };
        ClipperLib3.Clipper.prototype.ProcessIntersections = function(topY) {
          if (this.m_ActiveEdges === null)
            return true;
          try {
            this.BuildIntersectList(topY);
            if (this.m_IntersectList.length === 0)
              return true;
            if (this.m_IntersectList.length === 1 || this.FixupIntersectionOrder())
              this.ProcessIntersectList();
            else
              return false;
          } catch ($$e2) {
            this.m_SortedEdges = null;
            this.m_IntersectList.length = 0;
            ClipperLib3.Error("ProcessIntersections error");
          }
          this.m_SortedEdges = null;
          return true;
        };
        ClipperLib3.Clipper.prototype.BuildIntersectList = function(topY) {
          if (this.m_ActiveEdges === null)
            return;
          var e = this.m_ActiveEdges;
          this.m_SortedEdges = e;
          while (e !== null) {
            e.PrevInSEL = e.PrevInAEL;
            e.NextInSEL = e.NextInAEL;
            e.Curr.X = ClipperLib3.Clipper.TopX(e, topY);
            e = e.NextInAEL;
          }
          var isModified = true;
          while (isModified && this.m_SortedEdges !== null) {
            isModified = false;
            e = this.m_SortedEdges;
            while (e.NextInSEL !== null) {
              var eNext = e.NextInSEL;
              var pt = new ClipperLib3.IntPoint0();
              if (e.Curr.X > eNext.Curr.X) {
                this.IntersectPoint(e, eNext, pt);
                if (pt.Y < topY) {
                  pt = new ClipperLib3.IntPoint2(ClipperLib3.Clipper.TopX(e, topY), topY);
                }
                var newNode = new ClipperLib3.IntersectNode();
                newNode.Edge1 = e;
                newNode.Edge2 = eNext;
                newNode.Pt.X = pt.X;
                newNode.Pt.Y = pt.Y;
                if (ClipperLib3.use_xyz) newNode.Pt.Z = pt.Z;
                this.m_IntersectList.push(newNode);
                this.SwapPositionsInSEL(e, eNext);
                isModified = true;
              } else
                e = eNext;
            }
            if (e.PrevInSEL !== null)
              e.PrevInSEL.NextInSEL = null;
            else
              break;
          }
          this.m_SortedEdges = null;
        };
        ClipperLib3.Clipper.prototype.EdgesAdjacent = function(inode) {
          return inode.Edge1.NextInSEL === inode.Edge2 || inode.Edge1.PrevInSEL === inode.Edge2;
        };
        ClipperLib3.Clipper.IntersectNodeSort = function(node1, node2) {
          return node2.Pt.Y - node1.Pt.Y;
        };
        ClipperLib3.Clipper.prototype.FixupIntersectionOrder = function() {
          this.m_IntersectList.sort(this.m_IntersectNodeComparer);
          this.CopyAELToSEL();
          var cnt = this.m_IntersectList.length;
          for (var i = 0; i < cnt; i++) {
            if (!this.EdgesAdjacent(this.m_IntersectList[i])) {
              var j = i + 1;
              while (j < cnt && !this.EdgesAdjacent(this.m_IntersectList[j]))
                j++;
              if (j === cnt)
                return false;
              var tmp = this.m_IntersectList[i];
              this.m_IntersectList[i] = this.m_IntersectList[j];
              this.m_IntersectList[j] = tmp;
            }
            this.SwapPositionsInSEL(this.m_IntersectList[i].Edge1, this.m_IntersectList[i].Edge2);
          }
          return true;
        };
        ClipperLib3.Clipper.prototype.ProcessIntersectList = function() {
          for (var i = 0, ilen = this.m_IntersectList.length; i < ilen; i++) {
            var iNode = this.m_IntersectList[i];
            this.IntersectEdges(iNode.Edge1, iNode.Edge2, iNode.Pt);
            this.SwapPositionsInAEL(iNode.Edge1, iNode.Edge2);
          }
          this.m_IntersectList.length = 0;
        };
        var R1 = function(a) {
          return a < 0 ? Math.ceil(a - 0.5) : Math.round(a);
        };
        var R2 = function(a) {
          return a < 0 ? Math.ceil(a - 0.5) : Math.floor(a + 0.5);
        };
        var R3 = function(a) {
          return a < 0 ? -Math.round(Math.abs(a)) : Math.round(a);
        };
        var R4 = function(a) {
          if (a < 0) {
            a -= 0.5;
            return a < -2147483648 ? Math.ceil(a) : a | 0;
          } else {
            a += 0.5;
            return a > 2147483647 ? Math.floor(a) : a | 0;
          }
        };
        if (browser.msie) ClipperLib3.Clipper.Round = R1;
        else if (browser.chromium) ClipperLib3.Clipper.Round = R3;
        else if (browser.safari) ClipperLib3.Clipper.Round = R4;
        else ClipperLib3.Clipper.Round = R2;
        ClipperLib3.Clipper.TopX = function(edge, currentY) {
          if (currentY === edge.Top.Y)
            return edge.Top.X;
          return edge.Bot.X + ClipperLib3.Clipper.Round(edge.Dx * (currentY - edge.Bot.Y));
        };
        ClipperLib3.Clipper.prototype.IntersectPoint = function(edge1, edge2, ip) {
          ip.X = 0;
          ip.Y = 0;
          var b1, b2;
          if (edge1.Dx === edge2.Dx) {
            ip.Y = edge1.Curr.Y;
            ip.X = ClipperLib3.Clipper.TopX(edge1, ip.Y);
            return;
          }
          if (edge1.Delta.X === 0) {
            ip.X = edge1.Bot.X;
            if (ClipperLib3.ClipperBase.IsHorizontal(edge2)) {
              ip.Y = edge2.Bot.Y;
            } else {
              b2 = edge2.Bot.Y - edge2.Bot.X / edge2.Dx;
              ip.Y = ClipperLib3.Clipper.Round(ip.X / edge2.Dx + b2);
            }
          } else if (edge2.Delta.X === 0) {
            ip.X = edge2.Bot.X;
            if (ClipperLib3.ClipperBase.IsHorizontal(edge1)) {
              ip.Y = edge1.Bot.Y;
            } else {
              b1 = edge1.Bot.Y - edge1.Bot.X / edge1.Dx;
              ip.Y = ClipperLib3.Clipper.Round(ip.X / edge1.Dx + b1);
            }
          } else {
            b1 = edge1.Bot.X - edge1.Bot.Y * edge1.Dx;
            b2 = edge2.Bot.X - edge2.Bot.Y * edge2.Dx;
            var q = (b2 - b1) / (edge1.Dx - edge2.Dx);
            ip.Y = ClipperLib3.Clipper.Round(q);
            if (Math.abs(edge1.Dx) < Math.abs(edge2.Dx))
              ip.X = ClipperLib3.Clipper.Round(edge1.Dx * q + b1);
            else
              ip.X = ClipperLib3.Clipper.Round(edge2.Dx * q + b2);
          }
          if (ip.Y < edge1.Top.Y || ip.Y < edge2.Top.Y) {
            if (edge1.Top.Y > edge2.Top.Y) {
              ip.Y = edge1.Top.Y;
              ip.X = ClipperLib3.Clipper.TopX(edge2, edge1.Top.Y);
              return ip.X < edge1.Top.X;
            } else
              ip.Y = edge2.Top.Y;
            if (Math.abs(edge1.Dx) < Math.abs(edge2.Dx))
              ip.X = ClipperLib3.Clipper.TopX(edge1, ip.Y);
            else
              ip.X = ClipperLib3.Clipper.TopX(edge2, ip.Y);
          }
          if (ip.Y > edge1.Curr.Y) {
            ip.Y = edge1.Curr.Y;
            if (Math.abs(edge1.Dx) > Math.abs(edge2.Dx))
              ip.X = ClipperLib3.Clipper.TopX(edge2, ip.Y);
            else
              ip.X = ClipperLib3.Clipper.TopX(edge1, ip.Y);
          }
        };
        ClipperLib3.Clipper.prototype.ProcessEdgesAtTopOfScanbeam = function(topY) {
          var e = this.m_ActiveEdges;
          while (e !== null) {
            var IsMaximaEdge = this.IsMaxima(e, topY);
            if (IsMaximaEdge) {
              var eMaxPair = this.GetMaximaPairEx(e);
              IsMaximaEdge = eMaxPair === null || !ClipperLib3.ClipperBase.IsHorizontal(eMaxPair);
            }
            if (IsMaximaEdge) {
              if (this.StrictlySimple) {
                this.InsertMaxima(e.Top.X);
              }
              var ePrev = e.PrevInAEL;
              this.DoMaxima(e);
              if (ePrev === null)
                e = this.m_ActiveEdges;
              else
                e = ePrev.NextInAEL;
            } else {
              if (this.IsIntermediate(e, topY) && ClipperLib3.ClipperBase.IsHorizontal(e.NextInLML)) {
                e = this.UpdateEdgeIntoAEL(e);
                if (e.OutIdx >= 0)
                  this.AddOutPt(e, e.Bot);
                this.AddEdgeToSEL(e);
              } else {
                e.Curr.X = ClipperLib3.Clipper.TopX(e, topY);
                e.Curr.Y = topY;
              }
              if (ClipperLib3.use_xyz) {
                if (e.Top.Y === topY) e.Curr.Z = e.Top.Z;
                else if (e.Bot.Y === topY) e.Curr.Z = e.Bot.Z;
                else e.Curr.Z = 0;
              }
              if (this.StrictlySimple) {
                var ePrev = e.PrevInAEL;
                if (e.OutIdx >= 0 && e.WindDelta !== 0 && ePrev !== null && ePrev.OutIdx >= 0 && ePrev.Curr.X === e.Curr.X && ePrev.WindDelta !== 0) {
                  var ip = new ClipperLib3.IntPoint1(e.Curr);
                  if (ClipperLib3.use_xyz) {
                    this.SetZ(ip, ePrev, e);
                  }
                  var op = this.AddOutPt(ePrev, ip);
                  var op2 = this.AddOutPt(e, ip);
                  this.AddJoin(op, op2, ip);
                }
              }
              e = e.NextInAEL;
            }
          }
          this.ProcessHorizontals();
          this.m_Maxima = null;
          e = this.m_ActiveEdges;
          while (e !== null) {
            if (this.IsIntermediate(e, topY)) {
              var op = null;
              if (e.OutIdx >= 0)
                op = this.AddOutPt(e, e.Top);
              e = this.UpdateEdgeIntoAEL(e);
              var ePrev = e.PrevInAEL;
              var eNext = e.NextInAEL;
              if (ePrev !== null && ePrev.Curr.X === e.Bot.X && ePrev.Curr.Y === e.Bot.Y && op !== null && ePrev.OutIdx >= 0 && ePrev.Curr.Y === ePrev.Top.Y && ClipperLib3.ClipperBase.SlopesEqual5(e.Curr, e.Top, ePrev.Curr, ePrev.Top, this.m_UseFullRange) && e.WindDelta !== 0 && ePrev.WindDelta !== 0) {
                var op2 = this.AddOutPt(ePrev2, e.Bot);
                this.AddJoin(op, op2, e.Top);
              } else if (eNext !== null && eNext.Curr.X === e.Bot.X && eNext.Curr.Y === e.Bot.Y && op !== null && eNext.OutIdx >= 0 && eNext.Curr.Y === eNext.Top.Y && ClipperLib3.ClipperBase.SlopesEqual5(e.Curr, e.Top, eNext.Curr, eNext.Top, this.m_UseFullRange) && e.WindDelta !== 0 && eNext.WindDelta !== 0) {
                var op2 = this.AddOutPt(eNext, e.Bot);
                this.AddJoin(op, op2, e.Top);
              }
            }
            e = e.NextInAEL;
          }
        };
        ClipperLib3.Clipper.prototype.DoMaxima = function(e) {
          var eMaxPair = this.GetMaximaPairEx(e);
          if (eMaxPair === null) {
            if (e.OutIdx >= 0)
              this.AddOutPt(e, e.Top);
            this.DeleteFromAEL(e);
            return;
          }
          var eNext = e.NextInAEL;
          while (eNext !== null && eNext !== eMaxPair) {
            this.IntersectEdges(e, eNext, e.Top);
            this.SwapPositionsInAEL(e, eNext);
            eNext = e.NextInAEL;
          }
          if (e.OutIdx === -1 && eMaxPair.OutIdx === -1) {
            this.DeleteFromAEL(e);
            this.DeleteFromAEL(eMaxPair);
          } else if (e.OutIdx >= 0 && eMaxPair.OutIdx >= 0) {
            if (e.OutIdx >= 0) this.AddLocalMaxPoly(e, eMaxPair, e.Top);
            this.DeleteFromAEL(e);
            this.DeleteFromAEL(eMaxPair);
          } else if (ClipperLib3.use_lines && e.WindDelta === 0) {
            if (e.OutIdx >= 0) {
              this.AddOutPt(e, e.Top);
              e.OutIdx = ClipperLib3.ClipperBase.Unassigned;
            }
            this.DeleteFromAEL(e);
            if (eMaxPair.OutIdx >= 0) {
              this.AddOutPt(eMaxPair, e.Top);
              eMaxPair.OutIdx = ClipperLib3.ClipperBase.Unassigned;
            }
            this.DeleteFromAEL(eMaxPair);
          } else
            ClipperLib3.Error("DoMaxima error");
        };
        ClipperLib3.Clipper.ReversePaths = function(polys) {
          for (var i = 0, len = polys.length; i < len; i++)
            polys[i].reverse();
        };
        ClipperLib3.Clipper.Orientation = function(poly) {
          return ClipperLib3.Clipper.Area(poly) >= 0;
        };
        ClipperLib3.Clipper.prototype.PointCount = function(pts) {
          if (pts === null)
            return 0;
          var result = 0;
          var p = pts;
          do {
            result++;
            p = p.Next;
          } while (p !== pts);
          return result;
        };
        ClipperLib3.Clipper.prototype.BuildResult = function(polyg) {
          ClipperLib3.Clear(polyg);
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
            var outRec = this.m_PolyOuts[i];
            if (outRec.Pts === null)
              continue;
            var p = outRec.Pts.Prev;
            var cnt = this.PointCount(p);
            if (cnt < 2)
              continue;
            var pg = new Array(cnt);
            for (var j = 0; j < cnt; j++) {
              pg[j] = p.Pt;
              p = p.Prev;
            }
            polyg.push(pg);
          }
        };
        ClipperLib3.Clipper.prototype.BuildResult2 = function(polytree) {
          polytree.Clear();
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
            var outRec = this.m_PolyOuts[i];
            var cnt = this.PointCount(outRec.Pts);
            if (outRec.IsOpen && cnt < 2 || !outRec.IsOpen && cnt < 3)
              continue;
            this.FixHoleLinkage(outRec);
            var pn = new ClipperLib3.PolyNode();
            polytree.m_AllPolys.push(pn);
            outRec.PolyNode = pn;
            pn.m_polygon.length = cnt;
            var op = outRec.Pts.Prev;
            for (var j = 0; j < cnt; j++) {
              pn.m_polygon[j] = op.Pt;
              op = op.Prev;
            }
          }
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
            var outRec = this.m_PolyOuts[i];
            if (outRec.PolyNode === null)
              continue;
            else if (outRec.IsOpen) {
              outRec.PolyNode.IsOpen = true;
              polytree.AddChild(outRec.PolyNode);
            } else if (outRec.FirstLeft !== null && outRec.FirstLeft.PolyNode !== null)
              outRec.FirstLeft.PolyNode.AddChild(outRec.PolyNode);
            else
              polytree.AddChild(outRec.PolyNode);
          }
        };
        ClipperLib3.Clipper.prototype.FixupOutPolyline = function(outRec) {
          var pp = outRec.Pts;
          var lastPP = pp.Prev;
          while (pp !== lastPP) {
            pp = pp.Next;
            if (ClipperLib3.IntPoint.op_Equality(pp.Pt, pp.Prev.Pt)) {
              if (pp === lastPP) {
                lastPP = pp.Prev;
              }
              var tmpPP = pp.Prev;
              tmpPP.Next = pp.Next;
              pp.Next.Prev = tmpPP;
              pp = tmpPP;
            }
          }
          if (pp === pp.Prev) {
            outRec.Pts = null;
          }
        };
        ClipperLib3.Clipper.prototype.FixupOutPolygon = function(outRec) {
          var lastOK = null;
          outRec.BottomPt = null;
          var pp = outRec.Pts;
          var preserveCol = this.PreserveCollinear || this.StrictlySimple;
          for (; ; ) {
            if (pp.Prev === pp || pp.Prev === pp.Next) {
              outRec.Pts = null;
              return;
            }
            if (ClipperLib3.IntPoint.op_Equality(pp.Pt, pp.Next.Pt) || ClipperLib3.IntPoint.op_Equality(pp.Pt, pp.Prev.Pt) || ClipperLib3.ClipperBase.SlopesEqual4(pp.Prev.Pt, pp.Pt, pp.Next.Pt, this.m_UseFullRange) && (!preserveCol || !this.Pt2IsBetweenPt1AndPt3(pp.Prev.Pt, pp.Pt, pp.Next.Pt))) {
              lastOK = null;
              pp.Prev.Next = pp.Next;
              pp.Next.Prev = pp.Prev;
              pp = pp.Prev;
            } else if (pp === lastOK)
              break;
            else {
              if (lastOK === null)
                lastOK = pp;
              pp = pp.Next;
            }
          }
          outRec.Pts = pp;
        };
        ClipperLib3.Clipper.prototype.DupOutPt = function(outPt, InsertAfter) {
          var result = new ClipperLib3.OutPt();
          result.Pt.X = outPt.Pt.X;
          result.Pt.Y = outPt.Pt.Y;
          if (ClipperLib3.use_xyz) result.Pt.Z = outPt.Pt.Z;
          result.Idx = outPt.Idx;
          if (InsertAfter) {
            result.Next = outPt.Next;
            result.Prev = outPt;
            outPt.Next.Prev = result;
            outPt.Next = result;
          } else {
            result.Prev = outPt.Prev;
            result.Next = outPt;
            outPt.Prev.Next = result;
            outPt.Prev = result;
          }
          return result;
        };
        ClipperLib3.Clipper.prototype.GetOverlap = function(a1, a2, b1, b2, $val) {
          if (a1 < a2) {
            if (b1 < b2) {
              $val.Left = Math.max(a1, b1);
              $val.Right = Math.min(a2, b2);
            } else {
              $val.Left = Math.max(a1, b2);
              $val.Right = Math.min(a2, b1);
            }
          } else {
            if (b1 < b2) {
              $val.Left = Math.max(a2, b1);
              $val.Right = Math.min(a1, b2);
            } else {
              $val.Left = Math.max(a2, b2);
              $val.Right = Math.min(a1, b1);
            }
          }
          return $val.Left < $val.Right;
        };
        ClipperLib3.Clipper.prototype.JoinHorz = function(op1, op1b, op2, op2b, Pt, DiscardLeft) {
          var Dir1 = op1.Pt.X > op1b.Pt.X ? ClipperLib3.Direction.dRightToLeft : ClipperLib3.Direction.dLeftToRight;
          var Dir2 = op2.Pt.X > op2b.Pt.X ? ClipperLib3.Direction.dRightToLeft : ClipperLib3.Direction.dLeftToRight;
          if (Dir1 === Dir2)
            return false;
          if (Dir1 === ClipperLib3.Direction.dLeftToRight) {
            while (op1.Next.Pt.X <= Pt.X && op1.Next.Pt.X >= op1.Pt.X && op1.Next.Pt.Y === Pt.Y)
              op1 = op1.Next;
            if (DiscardLeft && op1.Pt.X !== Pt.X)
              op1 = op1.Next;
            op1b = this.DupOutPt(op1, !DiscardLeft);
            if (ClipperLib3.IntPoint.op_Inequality(op1b.Pt, Pt)) {
              op1 = op1b;
              op1.Pt.X = Pt.X;
              op1.Pt.Y = Pt.Y;
              if (ClipperLib3.use_xyz) op1.Pt.Z = Pt.Z;
              op1b = this.DupOutPt(op1, !DiscardLeft);
            }
          } else {
            while (op1.Next.Pt.X >= Pt.X && op1.Next.Pt.X <= op1.Pt.X && op1.Next.Pt.Y === Pt.Y)
              op1 = op1.Next;
            if (!DiscardLeft && op1.Pt.X !== Pt.X)
              op1 = op1.Next;
            op1b = this.DupOutPt(op1, DiscardLeft);
            if (ClipperLib3.IntPoint.op_Inequality(op1b.Pt, Pt)) {
              op1 = op1b;
              op1.Pt.X = Pt.X;
              op1.Pt.Y = Pt.Y;
              if (ClipperLib3.use_xyz) op1.Pt.Z = Pt.Z;
              op1b = this.DupOutPt(op1, DiscardLeft);
            }
          }
          if (Dir2 === ClipperLib3.Direction.dLeftToRight) {
            while (op2.Next.Pt.X <= Pt.X && op2.Next.Pt.X >= op2.Pt.X && op2.Next.Pt.Y === Pt.Y)
              op2 = op2.Next;
            if (DiscardLeft && op2.Pt.X !== Pt.X)
              op2 = op2.Next;
            op2b = this.DupOutPt(op2, !DiscardLeft);
            if (ClipperLib3.IntPoint.op_Inequality(op2b.Pt, Pt)) {
              op2 = op2b;
              op2.Pt.X = Pt.X;
              op2.Pt.Y = Pt.Y;
              if (ClipperLib3.use_xyz) op2.Pt.Z = Pt.Z;
              op2b = this.DupOutPt(op2, !DiscardLeft);
            }
          } else {
            while (op2.Next.Pt.X >= Pt.X && op2.Next.Pt.X <= op2.Pt.X && op2.Next.Pt.Y === Pt.Y)
              op2 = op2.Next;
            if (!DiscardLeft && op2.Pt.X !== Pt.X)
              op2 = op2.Next;
            op2b = this.DupOutPt(op2, DiscardLeft);
            if (ClipperLib3.IntPoint.op_Inequality(op2b.Pt, Pt)) {
              op2 = op2b;
              op2.Pt.X = Pt.X;
              op2.Pt.Y = Pt.Y;
              if (ClipperLib3.use_xyz) op2.Pt.Z = Pt.Z;
              op2b = this.DupOutPt(op2, DiscardLeft);
            }
          }
          if (Dir1 === ClipperLib3.Direction.dLeftToRight === DiscardLeft) {
            op1.Prev = op2;
            op2.Next = op1;
            op1b.Next = op2b;
            op2b.Prev = op1b;
          } else {
            op1.Next = op2;
            op2.Prev = op1;
            op1b.Prev = op2b;
            op2b.Next = op1b;
          }
          return true;
        };
        ClipperLib3.Clipper.prototype.JoinPoints = function(j, outRec1, outRec2) {
          var op1 = j.OutPt1, op1b = new ClipperLib3.OutPt();
          var op2 = j.OutPt2, op2b = new ClipperLib3.OutPt();
          var isHorizontal = j.OutPt1.Pt.Y === j.OffPt.Y;
          if (isHorizontal && ClipperLib3.IntPoint.op_Equality(j.OffPt, j.OutPt1.Pt) && ClipperLib3.IntPoint.op_Equality(j.OffPt, j.OutPt2.Pt)) {
            if (outRec1 !== outRec2) return false;
            op1b = j.OutPt1.Next;
            while (op1b !== op1 && ClipperLib3.IntPoint.op_Equality(op1b.Pt, j.OffPt))
              op1b = op1b.Next;
            var reverse1 = op1b.Pt.Y > j.OffPt.Y;
            op2b = j.OutPt2.Next;
            while (op2b !== op2 && ClipperLib3.IntPoint.op_Equality(op2b.Pt, j.OffPt))
              op2b = op2b.Next;
            var reverse2 = op2b.Pt.Y > j.OffPt.Y;
            if (reverse1 === reverse2)
              return false;
            if (reverse1) {
              op1b = this.DupOutPt(op1, false);
              op2b = this.DupOutPt(op2, true);
              op1.Prev = op2;
              op2.Next = op1;
              op1b.Next = op2b;
              op2b.Prev = op1b;
              j.OutPt1 = op1;
              j.OutPt2 = op1b;
              return true;
            } else {
              op1b = this.DupOutPt(op1, true);
              op2b = this.DupOutPt(op2, false);
              op1.Next = op2;
              op2.Prev = op1;
              op1b.Prev = op2b;
              op2b.Next = op1b;
              j.OutPt1 = op1;
              j.OutPt2 = op1b;
              return true;
            }
          } else if (isHorizontal) {
            op1b = op1;
            while (op1.Prev.Pt.Y === op1.Pt.Y && op1.Prev !== op1b && op1.Prev !== op2)
              op1 = op1.Prev;
            while (op1b.Next.Pt.Y === op1b.Pt.Y && op1b.Next !== op1 && op1b.Next !== op2)
              op1b = op1b.Next;
            if (op1b.Next === op1 || op1b.Next === op2)
              return false;
            op2b = op2;
            while (op2.Prev.Pt.Y === op2.Pt.Y && op2.Prev !== op2b && op2.Prev !== op1b)
              op2 = op2.Prev;
            while (op2b.Next.Pt.Y === op2b.Pt.Y && op2b.Next !== op2 && op2b.Next !== op1)
              op2b = op2b.Next;
            if (op2b.Next === op2 || op2b.Next === op1)
              return false;
            var $val = {
              Left: null,
              Right: null
            };
            if (!this.GetOverlap(op1.Pt.X, op1b.Pt.X, op2.Pt.X, op2b.Pt.X, $val))
              return false;
            var Left = $val.Left;
            var Right = $val.Right;
            var Pt = new ClipperLib3.IntPoint0();
            var DiscardLeftSide;
            if (op1.Pt.X >= Left && op1.Pt.X <= Right) {
              Pt.X = op1.Pt.X;
              Pt.Y = op1.Pt.Y;
              if (ClipperLib3.use_xyz) Pt.Z = op1.Pt.Z;
              DiscardLeftSide = op1.Pt.X > op1b.Pt.X;
            } else if (op2.Pt.X >= Left && op2.Pt.X <= Right) {
              Pt.X = op2.Pt.X;
              Pt.Y = op2.Pt.Y;
              if (ClipperLib3.use_xyz) Pt.Z = op2.Pt.Z;
              DiscardLeftSide = op2.Pt.X > op2b.Pt.X;
            } else if (op1b.Pt.X >= Left && op1b.Pt.X <= Right) {
              Pt.X = op1b.Pt.X;
              Pt.Y = op1b.Pt.Y;
              if (ClipperLib3.use_xyz) Pt.Z = op1b.Pt.Z;
              DiscardLeftSide = op1b.Pt.X > op1.Pt.X;
            } else {
              Pt.X = op2b.Pt.X;
              Pt.Y = op2b.Pt.Y;
              if (ClipperLib3.use_xyz) Pt.Z = op2b.Pt.Z;
              DiscardLeftSide = op2b.Pt.X > op2.Pt.X;
            }
            j.OutPt1 = op1;
            j.OutPt2 = op2;
            return this.JoinHorz(op1, op1b, op2, op2b, Pt, DiscardLeftSide);
          } else {
            op1b = op1.Next;
            while (ClipperLib3.IntPoint.op_Equality(op1b.Pt, op1.Pt) && op1b !== op1)
              op1b = op1b.Next;
            var Reverse1 = op1b.Pt.Y > op1.Pt.Y || !ClipperLib3.ClipperBase.SlopesEqual4(op1.Pt, op1b.Pt, j.OffPt, this.m_UseFullRange);
            if (Reverse1) {
              op1b = op1.Prev;
              while (ClipperLib3.IntPoint.op_Equality(op1b.Pt, op1.Pt) && op1b !== op1)
                op1b = op1b.Prev;
              if (op1b.Pt.Y > op1.Pt.Y || !ClipperLib3.ClipperBase.SlopesEqual4(op1.Pt, op1b.Pt, j.OffPt, this.m_UseFullRange))
                return false;
            }
            op2b = op2.Next;
            while (ClipperLib3.IntPoint.op_Equality(op2b.Pt, op2.Pt) && op2b !== op2)
              op2b = op2b.Next;
            var Reverse2 = op2b.Pt.Y > op2.Pt.Y || !ClipperLib3.ClipperBase.SlopesEqual4(op2.Pt, op2b.Pt, j.OffPt, this.m_UseFullRange);
            if (Reverse2) {
              op2b = op2.Prev;
              while (ClipperLib3.IntPoint.op_Equality(op2b.Pt, op2.Pt) && op2b !== op2)
                op2b = op2b.Prev;
              if (op2b.Pt.Y > op2.Pt.Y || !ClipperLib3.ClipperBase.SlopesEqual4(op2.Pt, op2b.Pt, j.OffPt, this.m_UseFullRange))
                return false;
            }
            if (op1b === op1 || op2b === op2 || op1b === op2b || outRec1 === outRec2 && Reverse1 === Reverse2)
              return false;
            if (Reverse1) {
              op1b = this.DupOutPt(op1, false);
              op2b = this.DupOutPt(op2, true);
              op1.Prev = op2;
              op2.Next = op1;
              op1b.Next = op2b;
              op2b.Prev = op1b;
              j.OutPt1 = op1;
              j.OutPt2 = op1b;
              return true;
            } else {
              op1b = this.DupOutPt(op1, true);
              op2b = this.DupOutPt(op2, false);
              op1.Next = op2;
              op2.Prev = op1;
              op1b.Prev = op2b;
              op2b.Next = op1b;
              j.OutPt1 = op1;
              j.OutPt2 = op1b;
              return true;
            }
          }
        };
        ClipperLib3.Clipper.GetBounds = function(paths) {
          var i = 0, cnt = paths.length;
          while (i < cnt && paths[i].length === 0) i++;
          if (i === cnt) return new ClipperLib3.IntRect(0, 0, 0, 0);
          var result = new ClipperLib3.IntRect();
          result.left = paths[i][0].X;
          result.right = result.left;
          result.top = paths[i][0].Y;
          result.bottom = result.top;
          for (; i < cnt; i++)
            for (var j = 0, jlen = paths[i].length; j < jlen; j++) {
              if (paths[i][j].X < result.left) result.left = paths[i][j].X;
              else if (paths[i][j].X > result.right) result.right = paths[i][j].X;
              if (paths[i][j].Y < result.top) result.top = paths[i][j].Y;
              else if (paths[i][j].Y > result.bottom) result.bottom = paths[i][j].Y;
            }
          return result;
        };
        ClipperLib3.Clipper.prototype.GetBounds2 = function(ops) {
          var opStart = ops;
          var result = new ClipperLib3.IntRect();
          result.left = ops.Pt.X;
          result.right = ops.Pt.X;
          result.top = ops.Pt.Y;
          result.bottom = ops.Pt.Y;
          ops = ops.Next;
          while (ops !== opStart) {
            if (ops.Pt.X < result.left)
              result.left = ops.Pt.X;
            if (ops.Pt.X > result.right)
              result.right = ops.Pt.X;
            if (ops.Pt.Y < result.top)
              result.top = ops.Pt.Y;
            if (ops.Pt.Y > result.bottom)
              result.bottom = ops.Pt.Y;
            ops = ops.Next;
          }
          return result;
        };
        ClipperLib3.Clipper.PointInPolygon = function(pt, path2) {
          var result = 0, cnt = path2.length;
          if (cnt < 3)
            return 0;
          var ip = path2[0];
          for (var i = 1; i <= cnt; ++i) {
            var ipNext = i === cnt ? path2[0] : path2[i];
            if (ipNext.Y === pt.Y) {
              if (ipNext.X === pt.X || ip.Y === pt.Y && ipNext.X > pt.X === ip.X < pt.X)
                return -1;
            }
            if (ip.Y < pt.Y !== ipNext.Y < pt.Y) {
              if (ip.X >= pt.X) {
                if (ipNext.X > pt.X)
                  result = 1 - result;
                else {
                  var d = (ip.X - pt.X) * (ipNext.Y - pt.Y) - (ipNext.X - pt.X) * (ip.Y - pt.Y);
                  if (d === 0)
                    return -1;
                  else if (d > 0 === ipNext.Y > ip.Y)
                    result = 1 - result;
                }
              } else {
                if (ipNext.X > pt.X) {
                  var d = (ip.X - pt.X) * (ipNext.Y - pt.Y) - (ipNext.X - pt.X) * (ip.Y - pt.Y);
                  if (d === 0)
                    return -1;
                  else if (d > 0 === ipNext.Y > ip.Y)
                    result = 1 - result;
                }
              }
            }
            ip = ipNext;
          }
          return result;
        };
        ClipperLib3.Clipper.prototype.PointInPolygon = function(pt, op) {
          var result = 0;
          var startOp = op;
          var ptx = pt.X, pty = pt.Y;
          var poly0x = op.Pt.X, poly0y = op.Pt.Y;
          do {
            op = op.Next;
            var poly1x = op.Pt.X, poly1y = op.Pt.Y;
            if (poly1y === pty) {
              if (poly1x === ptx || poly0y === pty && poly1x > ptx === poly0x < ptx)
                return -1;
            }
            if (poly0y < pty !== poly1y < pty) {
              if (poly0x >= ptx) {
                if (poly1x > ptx)
                  result = 1 - result;
                else {
                  var d = (poly0x - ptx) * (poly1y - pty) - (poly1x - ptx) * (poly0y - pty);
                  if (d === 0)
                    return -1;
                  if (d > 0 === poly1y > poly0y)
                    result = 1 - result;
                }
              } else {
                if (poly1x > ptx) {
                  var d = (poly0x - ptx) * (poly1y - pty) - (poly1x - ptx) * (poly0y - pty);
                  if (d === 0)
                    return -1;
                  if (d > 0 === poly1y > poly0y)
                    result = 1 - result;
                }
              }
            }
            poly0x = poly1x;
            poly0y = poly1y;
          } while (startOp !== op);
          return result;
        };
        ClipperLib3.Clipper.prototype.Poly2ContainsPoly1 = function(outPt1, outPt2) {
          var op = outPt1;
          do {
            var res = this.PointInPolygon(op.Pt, outPt2);
            if (res >= 0)
              return res > 0;
            op = op.Next;
          } while (op !== outPt1);
          return true;
        };
        ClipperLib3.Clipper.prototype.FixupFirstLefts1 = function(OldOutRec, NewOutRec) {
          var outRec, firstLeft;
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
            outRec = this.m_PolyOuts[i];
            firstLeft = ClipperLib3.Clipper.ParseFirstLeft(outRec.FirstLeft);
            if (outRec.Pts !== null && firstLeft === OldOutRec) {
              if (this.Poly2ContainsPoly1(outRec.Pts, NewOutRec.Pts))
                outRec.FirstLeft = NewOutRec;
            }
          }
        };
        ClipperLib3.Clipper.prototype.FixupFirstLefts2 = function(innerOutRec, outerOutRec) {
          var orfl = outerOutRec.FirstLeft;
          var outRec, firstLeft;
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
            outRec = this.m_PolyOuts[i];
            if (outRec.Pts === null || outRec === outerOutRec || outRec === innerOutRec)
              continue;
            firstLeft = ClipperLib3.Clipper.ParseFirstLeft(outRec.FirstLeft);
            if (firstLeft !== orfl && firstLeft !== innerOutRec && firstLeft !== outerOutRec)
              continue;
            if (this.Poly2ContainsPoly1(outRec.Pts, innerOutRec.Pts))
              outRec.FirstLeft = innerOutRec;
            else if (this.Poly2ContainsPoly1(outRec.Pts, outerOutRec.Pts))
              outRec.FirstLeft = outerOutRec;
            else if (outRec.FirstLeft === innerOutRec || outRec.FirstLeft === outerOutRec)
              outRec.FirstLeft = orfl;
          }
        };
        ClipperLib3.Clipper.prototype.FixupFirstLefts3 = function(OldOutRec, NewOutRec) {
          var outRec;
          var firstLeft;
          for (var i = 0, ilen = this.m_PolyOuts.length; i < ilen; i++) {
            outRec = this.m_PolyOuts[i];
            firstLeft = ClipperLib3.Clipper.ParseFirstLeft(outRec.FirstLeft);
            if (outRec.Pts !== null && firstLeft === OldOutRec)
              outRec.FirstLeft = NewOutRec;
          }
        };
        ClipperLib3.Clipper.ParseFirstLeft = function(FirstLeft) {
          while (FirstLeft !== null && FirstLeft.Pts === null)
            FirstLeft = FirstLeft.FirstLeft;
          return FirstLeft;
        };
        ClipperLib3.Clipper.prototype.JoinCommonEdges = function() {
          for (var i = 0, ilen = this.m_Joins.length; i < ilen; i++) {
            var join = this.m_Joins[i];
            var outRec1 = this.GetOutRec(join.OutPt1.Idx);
            var outRec2 = this.GetOutRec(join.OutPt2.Idx);
            if (outRec1.Pts === null || outRec2.Pts === null)
              continue;
            if (outRec1.IsOpen || outRec2.IsOpen) {
              continue;
            }
            var holeStateRec;
            if (outRec1 === outRec2)
              holeStateRec = outRec1;
            else if (this.OutRec1RightOfOutRec2(outRec1, outRec2))
              holeStateRec = outRec2;
            else if (this.OutRec1RightOfOutRec2(outRec2, outRec1))
              holeStateRec = outRec1;
            else
              holeStateRec = this.GetLowermostRec(outRec1, outRec2);
            if (!this.JoinPoints(join, outRec1, outRec2)) continue;
            if (outRec1 === outRec2) {
              outRec1.Pts = join.OutPt1;
              outRec1.BottomPt = null;
              outRec2 = this.CreateOutRec();
              outRec2.Pts = join.OutPt2;
              this.UpdateOutPtIdxs(outRec2);
              if (this.Poly2ContainsPoly1(outRec2.Pts, outRec1.Pts)) {
                outRec2.IsHole = !outRec1.IsHole;
                outRec2.FirstLeft = outRec1;
                if (this.m_UsingPolyTree)
                  this.FixupFirstLefts2(outRec2, outRec1);
                if ((outRec2.IsHole ^ this.ReverseSolution) == this.Area$1(outRec2) > 0)
                  this.ReversePolyPtLinks(outRec2.Pts);
              } else if (this.Poly2ContainsPoly1(outRec1.Pts, outRec2.Pts)) {
                outRec2.IsHole = outRec1.IsHole;
                outRec1.IsHole = !outRec2.IsHole;
                outRec2.FirstLeft = outRec1.FirstLeft;
                outRec1.FirstLeft = outRec2;
                if (this.m_UsingPolyTree)
                  this.FixupFirstLefts2(outRec1, outRec2);
                if ((outRec1.IsHole ^ this.ReverseSolution) == this.Area$1(outRec1) > 0)
                  this.ReversePolyPtLinks(outRec1.Pts);
              } else {
                outRec2.IsHole = outRec1.IsHole;
                outRec2.FirstLeft = outRec1.FirstLeft;
                if (this.m_UsingPolyTree)
                  this.FixupFirstLefts1(outRec1, outRec2);
              }
            } else {
              outRec2.Pts = null;
              outRec2.BottomPt = null;
              outRec2.Idx = outRec1.Idx;
              outRec1.IsHole = holeStateRec.IsHole;
              if (holeStateRec === outRec2)
                outRec1.FirstLeft = outRec2.FirstLeft;
              outRec2.FirstLeft = outRec1;
              if (this.m_UsingPolyTree)
                this.FixupFirstLefts3(outRec2, outRec1);
            }
          }
        };
        ClipperLib3.Clipper.prototype.UpdateOutPtIdxs = function(outrec) {
          var op = outrec.Pts;
          do {
            op.Idx = outrec.Idx;
            op = op.Prev;
          } while (op !== outrec.Pts);
        };
        ClipperLib3.Clipper.prototype.DoSimplePolygons = function() {
          var i = 0;
          while (i < this.m_PolyOuts.length) {
            var outrec = this.m_PolyOuts[i++];
            var op = outrec.Pts;
            if (op === null || outrec.IsOpen)
              continue;
            do {
              var op2 = op.Next;
              while (op2 !== outrec.Pts) {
                if (ClipperLib3.IntPoint.op_Equality(op.Pt, op2.Pt) && op2.Next !== op && op2.Prev !== op) {
                  var op3 = op.Prev;
                  var op4 = op2.Prev;
                  op.Prev = op4;
                  op4.Next = op;
                  op2.Prev = op3;
                  op3.Next = op2;
                  outrec.Pts = op;
                  var outrec2 = this.CreateOutRec();
                  outrec2.Pts = op2;
                  this.UpdateOutPtIdxs(outrec2);
                  if (this.Poly2ContainsPoly1(outrec2.Pts, outrec.Pts)) {
                    outrec2.IsHole = !outrec.IsHole;
                    outrec2.FirstLeft = outrec;
                    if (this.m_UsingPolyTree) this.FixupFirstLefts2(outrec2, outrec);
                  } else if (this.Poly2ContainsPoly1(outrec.Pts, outrec2.Pts)) {
                    outrec2.IsHole = outrec.IsHole;
                    outrec.IsHole = !outrec2.IsHole;
                    outrec2.FirstLeft = outrec.FirstLeft;
                    outrec.FirstLeft = outrec2;
                    if (this.m_UsingPolyTree) this.FixupFirstLefts2(outrec, outrec2);
                  } else {
                    outrec2.IsHole = outrec.IsHole;
                    outrec2.FirstLeft = outrec.FirstLeft;
                    if (this.m_UsingPolyTree) this.FixupFirstLefts1(outrec, outrec2);
                  }
                  op2 = op;
                }
                op2 = op2.Next;
              }
              op = op.Next;
            } while (op !== outrec.Pts);
          }
        };
        ClipperLib3.Clipper.Area = function(poly) {
          if (!Array.isArray(poly))
            return 0;
          var cnt = poly.length;
          if (cnt < 3)
            return 0;
          var a = 0;
          for (var i = 0, j = cnt - 1; i < cnt; ++i) {
            a += (poly[j].X + poly[i].X) * (poly[j].Y - poly[i].Y);
            j = i;
          }
          return -a * 0.5;
        };
        ClipperLib3.Clipper.prototype.Area = function(op) {
          var opFirst = op;
          if (op === null) return 0;
          var a = 0;
          do {
            a = a + (op.Prev.Pt.X + op.Pt.X) * (op.Prev.Pt.Y - op.Pt.Y);
            op = op.Next;
          } while (op !== opFirst);
          return a * 0.5;
        };
        ClipperLib3.Clipper.prototype.Area$1 = function(outRec) {
          return this.Area(outRec.Pts);
        };
        ClipperLib3.Clipper.SimplifyPolygon = function(poly, fillType) {
          var result = new Array();
          var c = new ClipperLib3.Clipper(0);
          c.StrictlySimple = true;
          c.AddPath(poly, ClipperLib3.PolyType.ptSubject, true);
          c.Execute(ClipperLib3.ClipType.ctUnion, result, fillType, fillType);
          return result;
        };
        ClipperLib3.Clipper.SimplifyPolygons = function(polys, fillType) {
          if (typeof fillType === "undefined") fillType = ClipperLib3.PolyFillType.pftEvenOdd;
          var result = new Array();
          var c = new ClipperLib3.Clipper(0);
          c.StrictlySimple = true;
          c.AddPaths(polys, ClipperLib3.PolyType.ptSubject, true);
          c.Execute(ClipperLib3.ClipType.ctUnion, result, fillType, fillType);
          return result;
        };
        ClipperLib3.Clipper.DistanceSqrd = function(pt1, pt2) {
          var dx = pt1.X - pt2.X;
          var dy = pt1.Y - pt2.Y;
          return dx * dx + dy * dy;
        };
        ClipperLib3.Clipper.DistanceFromLineSqrd = function(pt, ln1, ln2) {
          var A = ln1.Y - ln2.Y;
          var B = ln2.X - ln1.X;
          var C = A * ln1.X + B * ln1.Y;
          C = A * pt.X + B * pt.Y - C;
          return C * C / (A * A + B * B);
        };
        ClipperLib3.Clipper.SlopesNearCollinear = function(pt1, pt2, pt3, distSqrd) {
          if (Math.abs(pt1.X - pt2.X) > Math.abs(pt1.Y - pt2.Y)) {
            if (pt1.X > pt2.X === pt1.X < pt3.X)
              return ClipperLib3.Clipper.DistanceFromLineSqrd(pt1, pt2, pt3) < distSqrd;
            else if (pt2.X > pt1.X === pt2.X < pt3.X)
              return ClipperLib3.Clipper.DistanceFromLineSqrd(pt2, pt1, pt3) < distSqrd;
            else
              return ClipperLib3.Clipper.DistanceFromLineSqrd(pt3, pt1, pt2) < distSqrd;
          } else {
            if (pt1.Y > pt2.Y === pt1.Y < pt3.Y)
              return ClipperLib3.Clipper.DistanceFromLineSqrd(pt1, pt2, pt3) < distSqrd;
            else if (pt2.Y > pt1.Y === pt2.Y < pt3.Y)
              return ClipperLib3.Clipper.DistanceFromLineSqrd(pt2, pt1, pt3) < distSqrd;
            else
              return ClipperLib3.Clipper.DistanceFromLineSqrd(pt3, pt1, pt2) < distSqrd;
          }
        };
        ClipperLib3.Clipper.PointsAreClose = function(pt1, pt2, distSqrd) {
          var dx = pt1.X - pt2.X;
          var dy = pt1.Y - pt2.Y;
          return dx * dx + dy * dy <= distSqrd;
        };
        ClipperLib3.Clipper.ExcludeOp = function(op) {
          var result = op.Prev;
          result.Next = op.Next;
          op.Next.Prev = result;
          result.Idx = 0;
          return result;
        };
        ClipperLib3.Clipper.CleanPolygon = function(path2, distance) {
          if (typeof distance === "undefined") distance = 1.415;
          var cnt = path2.length;
          if (cnt === 0)
            return new Array();
          var outPts = new Array(cnt);
          for (var i = 0; i < cnt; ++i)
            outPts[i] = new ClipperLib3.OutPt();
          for (var i = 0; i < cnt; ++i) {
            outPts[i].Pt = path2[i];
            outPts[i].Next = outPts[(i + 1) % cnt];
            outPts[i].Next.Prev = outPts[i];
            outPts[i].Idx = 0;
          }
          var distSqrd = distance * distance;
          var op = outPts[0];
          while (op.Idx === 0 && op.Next !== op.Prev) {
            if (ClipperLib3.Clipper.PointsAreClose(op.Pt, op.Prev.Pt, distSqrd)) {
              op = ClipperLib3.Clipper.ExcludeOp(op);
              cnt--;
            } else if (ClipperLib3.Clipper.PointsAreClose(op.Prev.Pt, op.Next.Pt, distSqrd)) {
              ClipperLib3.Clipper.ExcludeOp(op.Next);
              op = ClipperLib3.Clipper.ExcludeOp(op);
              cnt -= 2;
            } else if (ClipperLib3.Clipper.SlopesNearCollinear(op.Prev.Pt, op.Pt, op.Next.Pt, distSqrd)) {
              op = ClipperLib3.Clipper.ExcludeOp(op);
              cnt--;
            } else {
              op.Idx = 1;
              op = op.Next;
            }
          }
          if (cnt < 3)
            cnt = 0;
          var result = new Array(cnt);
          for (var i = 0; i < cnt; ++i) {
            result[i] = new ClipperLib3.IntPoint1(op.Pt);
            op = op.Next;
          }
          outPts = null;
          return result;
        };
        ClipperLib3.Clipper.CleanPolygons = function(polys, distance) {
          var result = new Array(polys.length);
          for (var i = 0, ilen = polys.length; i < ilen; i++)
            result[i] = ClipperLib3.Clipper.CleanPolygon(polys[i], distance);
          return result;
        };
        ClipperLib3.Clipper.Minkowski = function(pattern, path2, IsSum, IsClosed) {
          var delta = IsClosed ? 1 : 0;
          var polyCnt = pattern.length;
          var pathCnt = path2.length;
          var result = new Array();
          if (IsSum)
            for (var i = 0; i < pathCnt; i++) {
              var p = new Array(polyCnt);
              for (var j = 0, jlen = pattern.length, ip = pattern[j]; j < jlen; j++, ip = pattern[j])
                p[j] = new ClipperLib3.IntPoint2(path2[i].X + ip.X, path2[i].Y + ip.Y);
              result.push(p);
            }
          else
            for (var i = 0; i < pathCnt; i++) {
              var p = new Array(polyCnt);
              for (var j = 0, jlen = pattern.length, ip = pattern[j]; j < jlen; j++, ip = pattern[j])
                p[j] = new ClipperLib3.IntPoint2(path2[i].X - ip.X, path2[i].Y - ip.Y);
              result.push(p);
            }
          var quads = new Array();
          for (var i = 0; i < pathCnt - 1 + delta; i++)
            for (var j = 0; j < polyCnt; j++) {
              var quad = new Array();
              quad.push(result[i % pathCnt][j % polyCnt]);
              quad.push(result[(i + 1) % pathCnt][j % polyCnt]);
              quad.push(result[(i + 1) % pathCnt][(j + 1) % polyCnt]);
              quad.push(result[i % pathCnt][(j + 1) % polyCnt]);
              if (!ClipperLib3.Clipper.Orientation(quad))
                quad.reverse();
              quads.push(quad);
            }
          return quads;
        };
        ClipperLib3.Clipper.MinkowskiSum = function(pattern, path_or_paths, pathIsClosed) {
          if (!(path_or_paths[0] instanceof Array)) {
            var path2 = path_or_paths;
            var paths = ClipperLib3.Clipper.Minkowski(pattern, path2, true, pathIsClosed);
            var c = new ClipperLib3.Clipper();
            c.AddPaths(paths, ClipperLib3.PolyType.ptSubject, true);
            c.Execute(ClipperLib3.ClipType.ctUnion, paths, ClipperLib3.PolyFillType.pftNonZero, ClipperLib3.PolyFillType.pftNonZero);
            return paths;
          } else {
            var paths = path_or_paths;
            var solution = new ClipperLib3.Paths();
            var c = new ClipperLib3.Clipper();
            for (var i = 0; i < paths.length; ++i) {
              var tmp = ClipperLib3.Clipper.Minkowski(pattern, paths[i], true, pathIsClosed);
              c.AddPaths(tmp, ClipperLib3.PolyType.ptSubject, true);
              if (pathIsClosed) {
                var path2 = ClipperLib3.Clipper.TranslatePath(paths[i], pattern[0]);
                c.AddPath(path2, ClipperLib3.PolyType.ptClip, true);
              }
            }
            c.Execute(
              ClipperLib3.ClipType.ctUnion,
              solution,
              ClipperLib3.PolyFillType.pftNonZero,
              ClipperLib3.PolyFillType.pftNonZero
            );
            return solution;
          }
        };
        ClipperLib3.Clipper.TranslatePath = function(path2, delta) {
          var outPath = new ClipperLib3.Path();
          for (var i = 0; i < path2.length; i++)
            outPath.push(new ClipperLib3.IntPoint2(path2[i].X + delta.X, path2[i].Y + delta.Y));
          return outPath;
        };
        ClipperLib3.Clipper.MinkowskiDiff = function(poly1, poly2) {
          var paths = ClipperLib3.Clipper.Minkowski(poly1, poly2, false, true);
          var c = new ClipperLib3.Clipper();
          c.AddPaths(paths, ClipperLib3.PolyType.ptSubject, true);
          c.Execute(ClipperLib3.ClipType.ctUnion, paths, ClipperLib3.PolyFillType.pftNonZero, ClipperLib3.PolyFillType.pftNonZero);
          return paths;
        };
        ClipperLib3.Clipper.PolyTreeToPaths = function(polytree) {
          var result = new Array();
          ClipperLib3.Clipper.AddPolyNodeToPaths(polytree, ClipperLib3.Clipper.NodeType.ntAny, result);
          return result;
        };
        ClipperLib3.Clipper.AddPolyNodeToPaths = function(polynode, nt, paths) {
          var match = true;
          switch (nt) {
            case ClipperLib3.Clipper.NodeType.ntOpen:
              return;
            case ClipperLib3.Clipper.NodeType.ntClosed:
              match = !polynode.IsOpen;
              break;
            default:
              break;
          }
          if (polynode.m_polygon.length > 0 && match)
            paths.push(polynode.m_polygon);
          for (var $i3 = 0, $t3 = polynode.Childs(), $l3 = $t3.length, pn = $t3[$i3]; $i3 < $l3; $i3++, pn = $t3[$i3])
            ClipperLib3.Clipper.AddPolyNodeToPaths(pn, nt, paths);
        };
        ClipperLib3.Clipper.OpenPathsFromPolyTree = function(polytree) {
          var result = new ClipperLib3.Paths();
          for (var i = 0, ilen = polytree.ChildCount(); i < ilen; i++)
            if (polytree.Childs()[i].IsOpen)
              result.push(polytree.Childs()[i].m_polygon);
          return result;
        };
        ClipperLib3.Clipper.ClosedPathsFromPolyTree = function(polytree) {
          var result = new ClipperLib3.Paths();
          ClipperLib3.Clipper.AddPolyNodeToPaths(polytree, ClipperLib3.Clipper.NodeType.ntClosed, result);
          return result;
        };
        Inherit(ClipperLib3.Clipper, ClipperLib3.ClipperBase);
        ClipperLib3.Clipper.NodeType = {
          ntAny: 0,
          ntOpen: 1,
          ntClosed: 2
        };
        ClipperLib3.ClipperOffset = function(miterLimit, arcTolerance) {
          if (typeof miterLimit === "undefined") miterLimit = 2;
          if (typeof arcTolerance === "undefined") arcTolerance = ClipperLib3.ClipperOffset.def_arc_tolerance;
          this.m_destPolys = new ClipperLib3.Paths();
          this.m_srcPoly = new ClipperLib3.Path();
          this.m_destPoly = new ClipperLib3.Path();
          this.m_normals = new Array();
          this.m_delta = 0;
          this.m_sinA = 0;
          this.m_sin = 0;
          this.m_cos = 0;
          this.m_miterLim = 0;
          this.m_StepsPerRad = 0;
          this.m_lowest = new ClipperLib3.IntPoint0();
          this.m_polyNodes = new ClipperLib3.PolyNode();
          this.MiterLimit = miterLimit;
          this.ArcTolerance = arcTolerance;
          this.m_lowest.X = -1;
        };
        ClipperLib3.ClipperOffset.two_pi = 6.28318530717959;
        ClipperLib3.ClipperOffset.def_arc_tolerance = 0.25;
        ClipperLib3.ClipperOffset.prototype.Clear = function() {
          ClipperLib3.Clear(this.m_polyNodes.Childs());
          this.m_lowest.X = -1;
        };
        ClipperLib3.ClipperOffset.Round = ClipperLib3.Clipper.Round;
        ClipperLib3.ClipperOffset.prototype.AddPath = function(path2, joinType, endType) {
          var highI = path2.length - 1;
          if (highI < 0)
            return;
          var newNode = new ClipperLib3.PolyNode();
          newNode.m_jointype = joinType;
          newNode.m_endtype = endType;
          if (endType === ClipperLib3.EndType.etClosedLine || endType === ClipperLib3.EndType.etClosedPolygon)
            while (highI > 0 && ClipperLib3.IntPoint.op_Equality(path2[0], path2[highI]))
              highI--;
          newNode.m_polygon.push(path2[0]);
          var j = 0, k = 0;
          for (var i = 1; i <= highI; i++)
            if (ClipperLib3.IntPoint.op_Inequality(newNode.m_polygon[j], path2[i])) {
              j++;
              newNode.m_polygon.push(path2[i]);
              if (path2[i].Y > newNode.m_polygon[k].Y || path2[i].Y === newNode.m_polygon[k].Y && path2[i].X < newNode.m_polygon[k].X)
                k = j;
            }
          if (endType === ClipperLib3.EndType.etClosedPolygon && j < 2) return;
          this.m_polyNodes.AddChild(newNode);
          if (endType !== ClipperLib3.EndType.etClosedPolygon)
            return;
          if (this.m_lowest.X < 0)
            this.m_lowest = new ClipperLib3.IntPoint2(this.m_polyNodes.ChildCount() - 1, k);
          else {
            var ip = this.m_polyNodes.Childs()[this.m_lowest.X].m_polygon[this.m_lowest.Y];
            if (newNode.m_polygon[k].Y > ip.Y || newNode.m_polygon[k].Y === ip.Y && newNode.m_polygon[k].X < ip.X)
              this.m_lowest = new ClipperLib3.IntPoint2(this.m_polyNodes.ChildCount() - 1, k);
          }
        };
        ClipperLib3.ClipperOffset.prototype.AddPaths = function(paths, joinType, endType) {
          for (var i = 0, ilen = paths.length; i < ilen; i++)
            this.AddPath(paths[i], joinType, endType);
        };
        ClipperLib3.ClipperOffset.prototype.FixOrientations = function() {
          if (this.m_lowest.X >= 0 && !ClipperLib3.Clipper.Orientation(this.m_polyNodes.Childs()[this.m_lowest.X].m_polygon)) {
            for (var i = 0; i < this.m_polyNodes.ChildCount(); i++) {
              var node = this.m_polyNodes.Childs()[i];
              if (node.m_endtype === ClipperLib3.EndType.etClosedPolygon || node.m_endtype === ClipperLib3.EndType.etClosedLine && ClipperLib3.Clipper.Orientation(node.m_polygon))
                node.m_polygon.reverse();
            }
          } else {
            for (var i = 0; i < this.m_polyNodes.ChildCount(); i++) {
              var node = this.m_polyNodes.Childs()[i];
              if (node.m_endtype === ClipperLib3.EndType.etClosedLine && !ClipperLib3.Clipper.Orientation(node.m_polygon))
                node.m_polygon.reverse();
            }
          }
        };
        ClipperLib3.ClipperOffset.GetUnitNormal = function(pt1, pt2) {
          var dx = pt2.X - pt1.X;
          var dy = pt2.Y - pt1.Y;
          if (dx === 0 && dy === 0)
            return new ClipperLib3.DoublePoint2(0, 0);
          var f = 1 / Math.sqrt(dx * dx + dy * dy);
          dx *= f;
          dy *= f;
          return new ClipperLib3.DoublePoint2(dy, -dx);
        };
        ClipperLib3.ClipperOffset.prototype.DoOffset = function(delta) {
          this.m_destPolys = new Array();
          this.m_delta = delta;
          if (ClipperLib3.ClipperBase.near_zero(delta)) {
            for (var i = 0; i < this.m_polyNodes.ChildCount(); i++) {
              var node = this.m_polyNodes.Childs()[i];
              if (node.m_endtype === ClipperLib3.EndType.etClosedPolygon)
                this.m_destPolys.push(node.m_polygon);
            }
            return;
          }
          if (this.MiterLimit > 2)
            this.m_miterLim = 2 / (this.MiterLimit * this.MiterLimit);
          else
            this.m_miterLim = 0.5;
          var y;
          if (this.ArcTolerance <= 0)
            y = ClipperLib3.ClipperOffset.def_arc_tolerance;
          else if (this.ArcTolerance > Math.abs(delta) * ClipperLib3.ClipperOffset.def_arc_tolerance)
            y = Math.abs(delta) * ClipperLib3.ClipperOffset.def_arc_tolerance;
          else
            y = this.ArcTolerance;
          var steps = 3.14159265358979 / Math.acos(1 - y / Math.abs(delta));
          this.m_sin = Math.sin(ClipperLib3.ClipperOffset.two_pi / steps);
          this.m_cos = Math.cos(ClipperLib3.ClipperOffset.two_pi / steps);
          this.m_StepsPerRad = steps / ClipperLib3.ClipperOffset.two_pi;
          if (delta < 0)
            this.m_sin = -this.m_sin;
          for (var i = 0; i < this.m_polyNodes.ChildCount(); i++) {
            var node = this.m_polyNodes.Childs()[i];
            this.m_srcPoly = node.m_polygon;
            var len = this.m_srcPoly.length;
            if (len === 0 || delta <= 0 && (len < 3 || node.m_endtype !== ClipperLib3.EndType.etClosedPolygon))
              continue;
            this.m_destPoly = new Array();
            if (len === 1) {
              if (node.m_jointype === ClipperLib3.JoinType.jtRound) {
                var X = 1, Y = 0;
                for (var j = 1; j <= steps; j++) {
                  this.m_destPoly.push(new ClipperLib3.IntPoint2(ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].X + X * delta), ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].Y + Y * delta)));
                  var X2 = X;
                  X = X * this.m_cos - this.m_sin * Y;
                  Y = X2 * this.m_sin + Y * this.m_cos;
                }
              } else {
                var X = -1, Y = -1;
                for (var j = 0; j < 4; ++j) {
                  this.m_destPoly.push(new ClipperLib3.IntPoint2(ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].X + X * delta), ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].Y + Y * delta)));
                  if (X < 0)
                    X = 1;
                  else if (Y < 0)
                    Y = 1;
                  else
                    X = -1;
                }
              }
              this.m_destPolys.push(this.m_destPoly);
              continue;
            }
            this.m_normals.length = 0;
            for (var j = 0; j < len - 1; j++)
              this.m_normals.push(ClipperLib3.ClipperOffset.GetUnitNormal(this.m_srcPoly[j], this.m_srcPoly[j + 1]));
            if (node.m_endtype === ClipperLib3.EndType.etClosedLine || node.m_endtype === ClipperLib3.EndType.etClosedPolygon)
              this.m_normals.push(ClipperLib3.ClipperOffset.GetUnitNormal(this.m_srcPoly[len - 1], this.m_srcPoly[0]));
            else
              this.m_normals.push(new ClipperLib3.DoublePoint1(this.m_normals[len - 2]));
            if (node.m_endtype === ClipperLib3.EndType.etClosedPolygon) {
              var k = len - 1;
              for (var j = 0; j < len; j++)
                k = this.OffsetPoint(j, k, node.m_jointype);
              this.m_destPolys.push(this.m_destPoly);
            } else if (node.m_endtype === ClipperLib3.EndType.etClosedLine) {
              var k = len - 1;
              for (var j = 0; j < len; j++)
                k = this.OffsetPoint(j, k, node.m_jointype);
              this.m_destPolys.push(this.m_destPoly);
              this.m_destPoly = new Array();
              var n = this.m_normals[len - 1];
              for (var j = len - 1; j > 0; j--)
                this.m_normals[j] = new ClipperLib3.DoublePoint2(-this.m_normals[j - 1].X, -this.m_normals[j - 1].Y);
              this.m_normals[0] = new ClipperLib3.DoublePoint2(-n.X, -n.Y);
              k = 0;
              for (var j = len - 1; j >= 0; j--)
                k = this.OffsetPoint(j, k, node.m_jointype);
              this.m_destPolys.push(this.m_destPoly);
            } else {
              var k = 0;
              for (var j = 1; j < len - 1; ++j)
                k = this.OffsetPoint(j, k, node.m_jointype);
              var pt1;
              if (node.m_endtype === ClipperLib3.EndType.etOpenButt) {
                var j = len - 1;
                pt1 = new ClipperLib3.IntPoint2(ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_normals[j].X * delta), ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_normals[j].Y * delta));
                this.m_destPoly.push(pt1);
                pt1 = new ClipperLib3.IntPoint2(ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X - this.m_normals[j].X * delta), ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y - this.m_normals[j].Y * delta));
                this.m_destPoly.push(pt1);
              } else {
                var j = len - 1;
                k = len - 2;
                this.m_sinA = 0;
                this.m_normals[j] = new ClipperLib3.DoublePoint2(-this.m_normals[j].X, -this.m_normals[j].Y);
                if (node.m_endtype === ClipperLib3.EndType.etOpenSquare)
                  this.DoSquare(j, k);
                else
                  this.DoRound(j, k);
              }
              for (var j = len - 1; j > 0; j--)
                this.m_normals[j] = new ClipperLib3.DoublePoint2(-this.m_normals[j - 1].X, -this.m_normals[j - 1].Y);
              this.m_normals[0] = new ClipperLib3.DoublePoint2(-this.m_normals[1].X, -this.m_normals[1].Y);
              k = len - 1;
              for (var j = k - 1; j > 0; --j)
                k = this.OffsetPoint(j, k, node.m_jointype);
              if (node.m_endtype === ClipperLib3.EndType.etOpenButt) {
                pt1 = new ClipperLib3.IntPoint2(ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].X - this.m_normals[0].X * delta), ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].Y - this.m_normals[0].Y * delta));
                this.m_destPoly.push(pt1);
                pt1 = new ClipperLib3.IntPoint2(ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].X + this.m_normals[0].X * delta), ClipperLib3.ClipperOffset.Round(this.m_srcPoly[0].Y + this.m_normals[0].Y * delta));
                this.m_destPoly.push(pt1);
              } else {
                k = 1;
                this.m_sinA = 0;
                if (node.m_endtype === ClipperLib3.EndType.etOpenSquare)
                  this.DoSquare(0, 1);
                else
                  this.DoRound(0, 1);
              }
              this.m_destPolys.push(this.m_destPoly);
            }
          }
        };
        ClipperLib3.ClipperOffset.prototype.Execute = function() {
          var a = arguments, ispolytree = a[0] instanceof ClipperLib3.PolyTree;
          if (!ispolytree) {
            var solution = a[0], delta = a[1];
            ClipperLib3.Clear(solution);
            this.FixOrientations();
            this.DoOffset(delta);
            var clpr = new ClipperLib3.Clipper(0);
            clpr.AddPaths(this.m_destPolys, ClipperLib3.PolyType.ptSubject, true);
            if (delta > 0) {
              clpr.Execute(ClipperLib3.ClipType.ctUnion, solution, ClipperLib3.PolyFillType.pftPositive, ClipperLib3.PolyFillType.pftPositive);
            } else {
              var r = ClipperLib3.Clipper.GetBounds(this.m_destPolys);
              var outer = new ClipperLib3.Path();
              outer.push(new ClipperLib3.IntPoint2(r.left - 10, r.bottom + 10));
              outer.push(new ClipperLib3.IntPoint2(r.right + 10, r.bottom + 10));
              outer.push(new ClipperLib3.IntPoint2(r.right + 10, r.top - 10));
              outer.push(new ClipperLib3.IntPoint2(r.left - 10, r.top - 10));
              clpr.AddPath(outer, ClipperLib3.PolyType.ptSubject, true);
              clpr.ReverseSolution = true;
              clpr.Execute(ClipperLib3.ClipType.ctUnion, solution, ClipperLib3.PolyFillType.pftNegative, ClipperLib3.PolyFillType.pftNegative);
              if (solution.length > 0)
                solution.splice(0, 1);
            }
          } else {
            var solution = a[0], delta = a[1];
            solution.Clear();
            this.FixOrientations();
            this.DoOffset(delta);
            var clpr = new ClipperLib3.Clipper(0);
            clpr.AddPaths(this.m_destPolys, ClipperLib3.PolyType.ptSubject, true);
            if (delta > 0) {
              clpr.Execute(ClipperLib3.ClipType.ctUnion, solution, ClipperLib3.PolyFillType.pftPositive, ClipperLib3.PolyFillType.pftPositive);
            } else {
              var r = ClipperLib3.Clipper.GetBounds(this.m_destPolys);
              var outer = new ClipperLib3.Path();
              outer.push(new ClipperLib3.IntPoint2(r.left - 10, r.bottom + 10));
              outer.push(new ClipperLib3.IntPoint2(r.right + 10, r.bottom + 10));
              outer.push(new ClipperLib3.IntPoint2(r.right + 10, r.top - 10));
              outer.push(new ClipperLib3.IntPoint2(r.left - 10, r.top - 10));
              clpr.AddPath(outer, ClipperLib3.PolyType.ptSubject, true);
              clpr.ReverseSolution = true;
              clpr.Execute(ClipperLib3.ClipType.ctUnion, solution, ClipperLib3.PolyFillType.pftNegative, ClipperLib3.PolyFillType.pftNegative);
              if (solution.ChildCount() === 1 && solution.Childs()[0].ChildCount() > 0) {
                var outerNode = solution.Childs()[0];
                solution.Childs()[0] = outerNode.Childs()[0];
                solution.Childs()[0].m_Parent = solution;
                for (var i = 1; i < outerNode.ChildCount(); i++)
                  solution.AddChild(outerNode.Childs()[i]);
              } else
                solution.Clear();
            }
          }
        };
        ClipperLib3.ClipperOffset.prototype.OffsetPoint = function(j, k, jointype) {
          this.m_sinA = this.m_normals[k].X * this.m_normals[j].Y - this.m_normals[j].X * this.m_normals[k].Y;
          if (Math.abs(this.m_sinA * this.m_delta) < 1) {
            var cosA = this.m_normals[k].X * this.m_normals[j].X + this.m_normals[j].Y * this.m_normals[k].Y;
            if (cosA > 0) {
              this.m_destPoly.push(new ClipperLib3.IntPoint2(
                ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_normals[k].X * this.m_delta),
                ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_normals[k].Y * this.m_delta)
              ));
              return k;
            }
          } else if (this.m_sinA > 1)
            this.m_sinA = 1;
          else if (this.m_sinA < -1)
            this.m_sinA = -1;
          if (this.m_sinA * this.m_delta < 0) {
            this.m_destPoly.push(new ClipperLib3.IntPoint2(
              ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_normals[k].X * this.m_delta),
              ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_normals[k].Y * this.m_delta)
            ));
            this.m_destPoly.push(new ClipperLib3.IntPoint1(this.m_srcPoly[j]));
            this.m_destPoly.push(new ClipperLib3.IntPoint2(
              ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_normals[j].X * this.m_delta),
              ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_normals[j].Y * this.m_delta)
            ));
          } else
            switch (jointype) {
              case ClipperLib3.JoinType.jtMiter: {
                var r = 1 + (this.m_normals[j].X * this.m_normals[k].X + this.m_normals[j].Y * this.m_normals[k].Y);
                if (r >= this.m_miterLim)
                  this.DoMiter(j, k, r);
                else
                  this.DoSquare(j, k);
                break;
              }
              case ClipperLib3.JoinType.jtSquare:
                this.DoSquare(j, k);
                break;
              case ClipperLib3.JoinType.jtRound:
                this.DoRound(j, k);
                break;
            }
          k = j;
          return k;
        };
        ClipperLib3.ClipperOffset.prototype.DoSquare = function(j, k) {
          var dx = Math.tan(Math.atan2(
            this.m_sinA,
            this.m_normals[k].X * this.m_normals[j].X + this.m_normals[k].Y * this.m_normals[j].Y
          ) / 4);
          this.m_destPoly.push(new ClipperLib3.IntPoint2(
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_delta * (this.m_normals[k].X - this.m_normals[k].Y * dx)),
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_delta * (this.m_normals[k].Y + this.m_normals[k].X * dx))
          ));
          this.m_destPoly.push(new ClipperLib3.IntPoint2(
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_delta * (this.m_normals[j].X + this.m_normals[j].Y * dx)),
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_delta * (this.m_normals[j].Y - this.m_normals[j].X * dx))
          ));
        };
        ClipperLib3.ClipperOffset.prototype.DoMiter = function(j, k, r) {
          var q = this.m_delta / r;
          this.m_destPoly.push(new ClipperLib3.IntPoint2(
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + (this.m_normals[k].X + this.m_normals[j].X) * q),
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + (this.m_normals[k].Y + this.m_normals[j].Y) * q)
          ));
        };
        ClipperLib3.ClipperOffset.prototype.DoRound = function(j, k) {
          var a = Math.atan2(
            this.m_sinA,
            this.m_normals[k].X * this.m_normals[j].X + this.m_normals[k].Y * this.m_normals[j].Y
          );
          var steps = Math.max(ClipperLib3.Cast_Int32(ClipperLib3.ClipperOffset.Round(this.m_StepsPerRad * Math.abs(a))), 1);
          var X = this.m_normals[k].X, Y = this.m_normals[k].Y, X2;
          for (var i = 0; i < steps; ++i) {
            this.m_destPoly.push(new ClipperLib3.IntPoint2(
              ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + X * this.m_delta),
              ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + Y * this.m_delta)
            ));
            X2 = X;
            X = X * this.m_cos - this.m_sin * Y;
            Y = X2 * this.m_sin + Y * this.m_cos;
          }
          this.m_destPoly.push(new ClipperLib3.IntPoint2(
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].X + this.m_normals[j].X * this.m_delta),
            ClipperLib3.ClipperOffset.Round(this.m_srcPoly[j].Y + this.m_normals[j].Y * this.m_delta)
          ));
        };
        ClipperLib3.Error = function(message) {
          try {
            throw new Error(message);
          } catch (err) {
            alert(err.message);
          }
        };
        ClipperLib3.JS = {};
        ClipperLib3.JS.AreaOfPolygon = function(poly, scale) {
          if (!scale) scale = 1;
          return ClipperLib3.Clipper.Area(poly) / (scale * scale);
        };
        ClipperLib3.JS.AreaOfPolygons = function(poly, scale) {
          if (!scale) scale = 1;
          var area = 0;
          for (var i = 0; i < poly.length; i++) {
            area += ClipperLib3.Clipper.Area(poly[i]);
          }
          return area / (scale * scale);
        };
        ClipperLib3.JS.BoundsOfPath = function(path2, scale) {
          return ClipperLib3.JS.BoundsOfPaths([path2], scale);
        };
        ClipperLib3.JS.BoundsOfPaths = function(paths, scale) {
          if (!scale) scale = 1;
          var bounds2 = ClipperLib3.Clipper.GetBounds(paths);
          bounds2.left /= scale;
          bounds2.bottom /= scale;
          bounds2.right /= scale;
          bounds2.top /= scale;
          return bounds2;
        };
        ClipperLib3.JS.Clean = function(polygon, delta) {
          if (!(polygon instanceof Array)) return [];
          var isPolygons = polygon[0] instanceof Array;
          var polygon = ClipperLib3.JS.Clone(polygon);
          if (typeof delta !== "number" || delta === null) {
            ClipperLib3.Error("Delta is not a number in Clean().");
            return polygon;
          }
          if (polygon.length === 0 || polygon.length === 1 && polygon[0].length === 0 || delta < 0) return polygon;
          if (!isPolygons) polygon = [polygon];
          var k_length = polygon.length;
          var len, poly, result, d, p, j, i;
          var results = [];
          for (var k = 0; k < k_length; k++) {
            poly = polygon[k];
            len = poly.length;
            if (len === 0) continue;
            else if (len < 3) {
              result = poly;
              results.push(result);
              continue;
            }
            result = poly;
            d = delta * delta;
            p = poly[0];
            j = 1;
            for (i = 1; i < len; i++) {
              if ((poly[i].X - p.X) * (poly[i].X - p.X) + (poly[i].Y - p.Y) * (poly[i].Y - p.Y) <= d)
                continue;
              result[j] = poly[i];
              p = poly[i];
              j++;
            }
            p = poly[j - 1];
            if ((poly[0].X - p.X) * (poly[0].X - p.X) + (poly[0].Y - p.Y) * (poly[0].Y - p.Y) <= d)
              j--;
            if (j < len)
              result.splice(j, len - j);
            if (result.length) results.push(result);
          }
          if (!isPolygons && results.length) results = results[0];
          else if (!isPolygons && results.length === 0) results = [];
          else if (isPolygons && results.length === 0) results = [
            []
          ];
          return results;
        };
        ClipperLib3.JS.Clone = function(polygon) {
          if (!(polygon instanceof Array)) return [];
          if (polygon.length === 0) return [];
          else if (polygon.length === 1 && polygon[0].length === 0) return [
            []
          ];
          var isPolygons = polygon[0] instanceof Array;
          if (!isPolygons) polygon = [polygon];
          var len = polygon.length, plen, i, j, result;
          var results = new Array(len);
          for (i = 0; i < len; i++) {
            plen = polygon[i].length;
            result = new Array(plen);
            for (j = 0; j < plen; j++) {
              result[j] = {
                X: polygon[i][j].X,
                Y: polygon[i][j].Y
              };
            }
            results[i] = result;
          }
          if (!isPolygons) results = results[0];
          return results;
        };
        ClipperLib3.JS.Lighten = function(polygon, tolerance) {
          if (!(polygon instanceof Array)) return [];
          if (typeof tolerance !== "number" || tolerance === null) {
            ClipperLib3.Error("Tolerance is not a number in Lighten().");
            return ClipperLib3.JS.Clone(polygon);
          }
          if (polygon.length === 0 || polygon.length === 1 && polygon[0].length === 0 || tolerance < 0) {
            return ClipperLib3.JS.Clone(polygon);
          }
          var isPolygons = polygon[0] instanceof Array;
          if (!isPolygons) polygon = [polygon];
          var i, j, poly, k, poly2, plen, A, B, P, d, rem, addlast;
          var bxax, byay, l, ax, ay;
          var len = polygon.length;
          var toleranceSq = tolerance * tolerance;
          var results = [];
          for (i = 0; i < len; i++) {
            poly = polygon[i];
            plen = poly.length;
            if (plen === 0) continue;
            for (k = 0; k < 1e6; k++) {
              poly2 = [];
              plen = poly.length;
              if (poly[plen - 1].X !== poly[0].X || poly[plen - 1].Y !== poly[0].Y) {
                addlast = 1;
                poly.push(
                  {
                    X: poly[0].X,
                    Y: poly[0].Y
                  }
                );
                plen = poly.length;
              } else addlast = 0;
              rem = [];
              for (j = 0; j < plen - 2; j++) {
                A = poly[j];
                P = poly[j + 1];
                B = poly[j + 2];
                ax = A.X;
                ay = A.Y;
                bxax = B.X - ax;
                byay = B.Y - ay;
                if (bxax !== 0 || byay !== 0) {
                  l = ((P.X - ax) * bxax + (P.Y - ay) * byay) / (bxax * bxax + byay * byay);
                  if (l > 1) {
                    ax = B.X;
                    ay = B.Y;
                  } else if (l > 0) {
                    ax += bxax * l;
                    ay += byay * l;
                  }
                }
                bxax = P.X - ax;
                byay = P.Y - ay;
                d = bxax * bxax + byay * byay;
                if (d <= toleranceSq) {
                  rem[j + 1] = 1;
                  j++;
                }
              }
              poly2.push(
                {
                  X: poly[0].X,
                  Y: poly[0].Y
                }
              );
              for (j = 1; j < plen - 1; j++)
                if (!rem[j]) poly2.push(
                  {
                    X: poly[j].X,
                    Y: poly[j].Y
                  }
                );
              poly2.push(
                {
                  X: poly[plen - 1].X,
                  Y: poly[plen - 1].Y
                }
              );
              if (addlast) poly.pop();
              if (!rem.length) break;
              else poly = poly2;
            }
            plen = poly2.length;
            if (poly2[plen - 1].X === poly2[0].X && poly2[plen - 1].Y === poly2[0].Y) {
              poly2.pop();
            }
            if (poly2.length > 2)
              results.push(poly2);
          }
          if (!isPolygons) {
            results = results[0];
          }
          if (typeof results === "undefined") {
            results = [];
          }
          return results;
        };
        ClipperLib3.JS.PerimeterOfPath = function(path2, closed, scale) {
          if (typeof path2 === "undefined") return 0;
          var sqrt = Math.sqrt;
          var perimeter = 0;
          var p1, p2, p1x = 0, p1y = 0, p2x = 0, p2y = 0;
          var j = path2.length;
          if (j < 2) return 0;
          if (closed) {
            path2[j] = path2[0];
            j++;
          }
          while (--j) {
            p1 = path2[j];
            p1x = p1.X;
            p1y = p1.Y;
            p2 = path2[j - 1];
            p2x = p2.X;
            p2y = p2.Y;
            perimeter += sqrt((p1x - p2x) * (p1x - p2x) + (p1y - p2y) * (p1y - p2y));
          }
          if (closed) path2.pop();
          return perimeter / scale;
        };
        ClipperLib3.JS.PerimeterOfPaths = function(paths, closed, scale) {
          if (!scale) scale = 1;
          var perimeter = 0;
          for (var i = 0; i < paths.length; i++) {
            perimeter += ClipperLib3.JS.PerimeterOfPath(paths[i], closed, scale);
          }
          return perimeter;
        };
        ClipperLib3.JS.ScaleDownPath = function(path2, scale) {
          var i, p;
          if (!scale) scale = 1;
          i = path2.length;
          while (i--) {
            p = path2[i];
            p.X = p.X / scale;
            p.Y = p.Y / scale;
          }
        };
        ClipperLib3.JS.ScaleDownPaths = function(paths, scale) {
          var i, j, p;
          if (!scale) scale = 1;
          i = paths.length;
          while (i--) {
            j = paths[i].length;
            while (j--) {
              p = paths[i][j];
              p.X = p.X / scale;
              p.Y = p.Y / scale;
            }
          }
        };
        ClipperLib3.JS.ScaleUpPath = function(path2, scale) {
          var i, p, round = Math.round;
          if (!scale) scale = 1;
          i = path2.length;
          while (i--) {
            p = path2[i];
            p.X = round(p.X * scale);
            p.Y = round(p.Y * scale);
          }
        };
        ClipperLib3.JS.ScaleUpPaths = function(paths, scale) {
          var i, j, p, round = Math.round;
          if (!scale) scale = 1;
          i = paths.length;
          while (i--) {
            j = paths[i].length;
            while (j--) {
              p = paths[i][j];
              p.X = round(p.X * scale);
              p.Y = round(p.Y * scale);
            }
          }
        };
        ClipperLib3.ExPolygons = function() {
          return [];
        };
        ClipperLib3.ExPolygon = function() {
          this.outer = null;
          this.holes = null;
        };
        ClipperLib3.JS.AddOuterPolyNodeToExPolygons = function(polynode, expolygons) {
          var ep = new ClipperLib3.ExPolygon();
          ep.outer = polynode.Contour();
          var childs = polynode.Childs();
          var ilen = childs.length;
          ep.holes = new Array(ilen);
          var node, n, i, j, childs2, jlen;
          for (i = 0; i < ilen; i++) {
            node = childs[i];
            ep.holes[i] = node.Contour();
            for (j = 0, childs2 = node.Childs(), jlen = childs2.length; j < jlen; j++) {
              n = childs2[j];
              ClipperLib3.JS.AddOuterPolyNodeToExPolygons(n, expolygons);
            }
          }
          expolygons.push(ep);
        };
        ClipperLib3.JS.ExPolygonsToPaths = function(expolygons) {
          var a, i, alen, ilen;
          var paths = new ClipperLib3.Paths();
          for (a = 0, alen = expolygons.length; a < alen; a++) {
            paths.push(expolygons[a].outer);
            for (i = 0, ilen = expolygons[a].holes.length; i < ilen; i++) {
              paths.push(expolygons[a].holes[i]);
            }
          }
          return paths;
        };
        ClipperLib3.JS.PolyTreeToExPolygons = function(polytree) {
          var expolygons = new ClipperLib3.ExPolygons();
          var node, i, childs, ilen;
          for (i = 0, childs = polytree.Childs(), ilen = childs.length; i < ilen; i++) {
            node = childs[i];
            ClipperLib3.JS.AddOuterPolyNodeToExPolygons(node, expolygons);
          }
          return expolygons;
        };
      })();
    }
  });

  // scripts/woodblock-engine-entry.js
  var woodblock_engine_entry_exports = {};
  __export(woodblock_engine_entry_exports, {
    diagnose: () => diagnose,
    findPreviewTargets: () => findPreviewTargets,
    findSourceRange: () => findSourceRange,
    formatPreviewSelection: () => formatPreviewSelection,
    getCompletions: () => getCompletions,
    getConfiguredInstalledFonts: () => getConfiguredInstalledFonts2,
    getHoverInfo: () => getHoverInfo,
    hasBanxinSetupBlock: () => hasBanxinSetupBlock2,
    hasFishtailSetupBlock: () => hasFishtailSetupBlock2,
    hasFontSetupBlock: () => hasFontSetupBlock2,
    inspectGlyphs: () => inspectGlyphs,
    render: () => render,
    renderFishtailPreview: () => renderFishtailPreview,
    upsertFishtailSetupEntry: () => upsertFishtailSetupEntry2,
    upsertFontSetupEntry: () => upsertFontSetupEntry2
  });

  // engine/language/lexical.js
  var ESCAPABLE = /* @__PURE__ */ new Set(["\\", "%", "{", "}", "[", "]", ";", ":"]);
  function isEscaped(source, index) {
    let count = 0;
    while (index > 0 && source[--index] === "\\") count++;
    return count % 2 === 1;
  }
  function stripLineComment(source) {
    for (let index = 0; index < source.length; index++) {
      if (source[index] === "%" && !isEscaped(source, index)) return source.slice(0, index);
    }
    return source;
  }
  function normalizeCommandWhitespace(source) {
    return source.replace(/\\([A-Za-z]+)[\t ]+(?=[\[{])/gu, (match, name, index) => isEscaped(source, index) ? match : "\\" + name);
  }
  function decodeEscapes(source) {
    return source.replace(/\\([\\%{}\[\];:])/gu, "$1");
  }
  function maskEscapes(source) {
    return source.replace(/\\[\\%{}\[\];:]/gu, "  ");
  }

  // engine/language/commands.json
  var commands_default = {
    setup: {
      type: "preamble",
      allowedIn: ["preamble"],
      namedTargets: ["font", "layout", "section", "subsection", "banxin", "fishtail", "parlayout", "profile", "meipi", "sidetext", "sidenote"],
      inlineError: "Setup blocks must precede document content."
    },
    fontsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "font" },
    geometry: { type: "preamble", allowedIn: ["preamble"], setupTarget: "geometry" },
    layoutsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "layout" },
    metadata: { type: "preamble", allowedIn: ["preamble"], setupTarget: "metadata" },
    banxinsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "banxin" },
    fishtailsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "fishtail" },
    parlayoutsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "parlayout" },
    titlepagesetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "titlepage" },
    sectionsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "section" },
    subsectionsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "subsection" },
    profilesetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "profile" },
    meipisetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "meipi" },
    sidetextsetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "sidetext" },
    sidenotesetup: { type: "preamble", allowedIn: ["preamble"], setupTarget: "sidenote" },
    input: { type: "preamble", allowedIn: ["preamble"] },
    document: {
      type: "environment",
      allowedIn: ["root"],
      children: ["block", "paragraph"]
    },
    titlepage: {
      type: "environment",
      allowedIn: ["document"],
      children: ["topbox", "col"],
      inlineError: "Standalone \\titlepage is no longer supported; use \\begin{titlepage}...\\end{titlepage}."
    },
    juanopening: {
      type: "environment",
      allowedIn: ["after:juan"],
      children: ["scope", "inline", "meta"]
    },
    attributions: {
      type: "environment",
      allowedIn: ["document"],
      children: ["entry"]
    },
    entry: {
      type: "block",
      allowedIn: ["attributions"]
    },
    begin: {
      type: "environment",
      allowedIn: ["root", "document"],
      inlineError: "\\begin{...} is not allowed inline."
    },
    end: {
      type: "environment",
      allowedIn: ["root", "document"],
      inlineError: "\\end{...} is not allowed inline."
    },
    juan: {
      type: "block",
      allowedIn: ["document"],
      inlineError: "\\juan must appear on its own line or paragraph."
    },
    section: {
      type: "block",
      allowedIn: ["document"],
      inlineError: "\\section must appear on its own line or paragraph."
    },
    subsection: {
      type: "block",
      allowedIn: ["document"],
      inlineError: "\\subsection must appear on its own line or paragraph."
    },
    useprofile: {
      type: "block",
      allowedIn: ["document"]
    },
    image: {
      type: "block",
      allowedIn: ["document"],
      inlineError: "\\image must appear on its own source line."
    },
    newpage: {
      type: "block",
      allowedIn: ["document"],
      inlineError: "\\newpage must appear on its own line or paragraph."
    },
    newfolio: {
      type: "block",
      allowedIn: ["document"],
      inlineError: "\\newfolio must appear on its own line or paragraph."
    },
    include: {
      type: "block",
      allowedIn: ["document"]
    },
    parlayout: {
      type: "block",
      allowedIn: ["document", "scope"],
      inlineError: "Paragraph layout declarations must occur between paragraphs."
    },
    topbox: {
      type: "block",
      allowedIn: ["titlepage"]
    },
    col: {
      type: "block",
      allowedIn: ["titlepage"]
    },
    text: {
      type: "inline",
      allowedIn: ["document", "scope", "inline"]
    },
    dcol: {
      type: "inline",
      allowedIn: ["inline:top"]
    },
    hcol: {
      type: "inline",
      allowedIn: ["inline:top"]
    },
    lcol: {
      type: "inline",
      allowedIn: ["inline:top"]
    },
    rcol: {
      type: "inline",
      allowedIn: ["inline:top"]
    },
    small: {
      type: "inline",
      allowedIn: ["inline"],
      noSelfNest: true
    },
    sm: {
      type: "inline",
      allowedIn: ["inline"],
      noSelfNest: true
    },
    m: {
      type: "inline",
      allowedIn: ["inline"],
      noSelfNest: true
    },
    tai: {
      type: "inline",
      allowedIn: ["inline"]
    },
    nuotai: {
      type: "inline",
      allowedIn: ["inline"]
    },
    newline: {
      type: "inline",
      allowedIn: ["inline"]
    },
    lastcol: {
      type: "inline",
      allowedIn: ["inline"]
    },
    pushup: {
      type: "inline",
      allowedIn: ["paragraphStart"],
      inlineError: "\\pushup is only allowed at paragraph start."
    },
    meta: {
      type: "inline",
      allowedIn: ["banxin", "headingTemplate", "titlepage", "juanopening"]
    },
    meipi: {
      type: "inline",
      allowedIn: ["inline"]
    },
    sidetext: {
      type: "inline",
      allowedIn: ["inline"]
    },
    sidenote: {
      type: "inline",
      allowedIn: ["inline"]
    }
  };

  // engine/language/metadata.js
  var DYNAMIC_METADATA_DEFAULTS = Object.freeze({
    juan: "",
    "juan-full": "",
    section: "",
    "section-full": "",
    subsection: "",
    "subsection-full": "",
    leaf: ""
  });
  function createMetadataError(message, lineNumber = null) {
    const error = new Error(lineNumber ? `Line ${lineNumber}: ${message}` : message);
    error.name = "SyntaxError";
    error.lineNumber = lineNumber;
    return error;
  }
  function createJuanMetadataContext(baseMetadata = {}, abbreviation = "", fullName = "") {
    return {
      ...baseMetadata,
      section: "",
      "section-full": "",
      subsection: "",
      "subsection-full": "",
      juan: abbreviation,
      "juan-full": fullName,
      leaf: ""
    };
  }
  function createInitialDynamicMetadata2(baseMetadata = {}) {
    return {
      ...DYNAMIC_METADATA_DEFAULTS,
      ...baseMetadata
    };
  }
  function mapMetadataReferences(sourceText, replace, lineNumber = null) {
    return String(sourceText).replace(/\\meta\b(?:\s*\[([^\[\]]*)\])?/gu, (_match, reference, index, source) => {
      if (isEscaped(source, index)) return _match;
      const key = reference?.trim().match(/^\.([A-Za-z][A-Za-z0-9-]*)$/u)?.[1];
      if (!key) {
        throw createMetadataError("Use \\meta[.field] with one dotted metadata reference; the braced form is no longer supported.", lineNumber);
      }
      return replace(key);
    });
  }
  function resolveMetadataReferences(sourceText, metadata, lineNumber, options = {}) {
    const allowMissingKeys = options.allowMissingKeys ?? DYNAMIC_METADATA_DEFAULTS;
    return mapMetadataReferences(sourceText, (key) => {
      if (!Object.hasOwn(metadata, key)) {
        if (Object.hasOwn(allowMissingKeys, key)) {
          return allowMissingKeys[key];
        }
        throw createMetadataError(`Unknown metadata key "${key}".`, lineNumber);
      }
      return metadata[key];
    }, lineNumber);
  }
  function resolveBanxinSetupMetadata(banxinSetup, metadata, lineNumber, options = {}) {
    if (!banxinSetup) {
      return null;
    }
    function resolveTextSlot(slot) {
      return {
        ...slot,
        text: decodeEscapes(resolveMetadataReferences(slot?.text ?? "", metadata, lineNumber, options))
      };
    }
    return {
      ...banxinSetup.width != null ? { width: banxinSetup.width } : {},
      ...banxinSetup.text ? { text: structuredClone(banxinSetup.text) } : {},
      ...banxinSetup.fishtailStyles ? { fishtailStyles: structuredClone(banxinSetup.fishtailStyles) } : {},
      ratios: [...banxinSetup.ratios],
      parts: banxinSetup.parts.map((part) => ({
        ...part,
        full: resolveTextSlot(part.full),
        both: resolveTextSlot(part.both),
        left: resolveTextSlot(part.left),
        right: resolveTextSlot(part.right)
      }))
    };
  }

  // engine/language/ast.js
  var SETUP_COMMANDS = Object.freeze({
    font: "fontsetup",
    geometry: "geometry",
    layout: "layoutsetup",
    metadata: "metadata",
    banxin: "banxinsetup",
    fishtail: "fishtailsetup",
    parlayout: "parlayoutsetup",
    titlepage: "titlepagesetup",
    section: "sectionsetup",
    subsection: "subsectionsetup",
    profile: "profilesetup",
    meipi: "meipisetup",
    sidetext: "sidetextsetup",
    sidenote: "sidenotesetup"
  });
  var SETUP_TARGETS = Object.freeze(Object.fromEntries(
    Object.entries(SETUP_COMMANDS).map(([target, command]) => [command, target])
  ));
  var DEFAULT_LAYOUT_DIRECTIVES = Object.freeze({
    rightAlign: false,
    topIndent: 0,
    bottomIndent: 0
  });
  var DEFAULT_GEOMETRY = Object.freeze({
    frame: null
  });
  var DEFAULT_METADATA = Object.freeze({});
  var DEFAULT_TITLE_PAGE_COLUMN_DIRECTIVES = Object.freeze({
    valign: "center",
    top: 0,
    bottom: 0,
    font: null,
    size: 1,
    pointSizePt: null,
    step: 0,
    spacing: "em"
  });
  var TRAILING_PUNCTUATION = /* @__PURE__ */ new Set(["\u3002", "\u3001"]);
  function splitSourceLines(sourceText) {
    return String(sourceText).split(/\r\n|\r|\n/);
  }
  function getLineText(line) {
    return typeof line === "string" ? line : line.text;
  }
  function stripCommentFromLine(lineText) {
    const sourceLine = String(lineText);
    const text = stripLineComment(sourceLine);
    return { text, commentOnly: text.length < sourceLine.length && !text.trim() };
  }
  function normalizeTextDocumentLines(sourceText) {
    return splitSourceLines(sourceText).map((originalText, index) => {
      const { text, commentOnly } = stripCommentFromLine(originalText);
      const old = maskEscapes(text).match(/\\(fontsetup|geometry|layoutsetup|metadata|banxinsetup|fishtailsetup|parlayoutsetup|titlepagesetup|sectionsetup|subsectionsetup|profilesetup|meipisetup|sidetextsetup|sidenotesetup)\b/u);
      if (old) {
        const target = SETUP_TARGETS[old[1]];
        throw createSyntaxError(`Use \\setup[${target}][...] instead of \\${old[1]}.`, index + 1);
      }
      if (/\\(?:begin|end)\{parlayout\}/u.test(normalizeCommandWhitespace(maskEscapes(text)))) throw createSyntaxError("Use { \\parlayout[...] content } instead of the parlayout environment.");
      let normalized = normalizeCommandWhitespace(text);
      if (/^\s*\\setup\b/u.test(normalized)) {
        const setup = normalized.match(/^(\s*)\\setup\[([a-z]+)\]\s*(?:\[([\p{L}_][\p{L}\p{N}_-]*)\]\s*)?\[/u);
        const targets = SETUP_COMMANDS;
        if (!setup || !targets[setup[2]]) throw createSyntaxError("Use \\setup[target][...] with a supported setup target.");
        if (setup[3] && !["font", "layout", "section", "subsection", "banxin", "fishtail", "parlayout", "profile", "meipi", "sidetext", "sidenote"].includes(setup[2])) throw createSyntaxError("This setup target does not support named definitions.");
        normalized = setup[1] + "\\" + targets[setup[2]] + (setup[3] ? "[" + setup[3] + "]" : "") + "[" + normalized.slice(setup[0].length);
      }
      return {
        originalText,
        text: normalized,
        commentOnly
      };
    });
  }
  function createSyntaxError(message, lineNumber = null) {
    const error = new Error(lineNumber ? `Line ${lineNumber}: ${message}` : message);
    error.name = "SyntaxError";
    error.lineNumber = lineNumber;
    return error;
  }
  function createTokenDescriptor(type, content = null, meta = {}) {
    return {
      type,
      content,
      trailingMarks: [],
      ...meta
    };
  }
  function createLayoutDirectives(overrides = {}) {
    return {
      ...DEFAULT_LAYOUT_DIRECTIVES,
      ...overrides
    };
  }
  function createGeometry(overrides = {}) {
    return {
      ...DEFAULT_GEOMETRY,
      ...overrides
    };
  }
  function createMetadata(overrides = {}) {
    return {
      ...DEFAULT_METADATA,
      ...overrides
    };
  }
  function createTitlePageColumnDirectives(overrides = {}) {
    return {
      ...DEFAULT_TITLE_PAGE_COLUMN_DIRECTIVES,
      ...overrides
    };
  }
  function createParagraphNode({
    pushUp,
    tokens,
    source,
    lineNumber,
    directives = DEFAULT_LAYOUT_DIRECTIVES,
    forceLastColumn = false
  }) {
    return {
      type: "Paragraph",
      pushUp,
      tokens,
      source,
      lineNumber,
      directives: createLayoutDirectives(directives),
      forceLastColumn
    };
  }
  function createFlowBreakNode(breakKind, source, lineNumber) {
    return {
      type: "FlowBreak",
      breakKind,
      source,
      lineNumber
    };
  }
  function createTitlePageNode({
    topBox,
    setup,
    columns,
    startLine,
    endLine,
    sourceLines
  }) {
    return {
      type: "TitlePage",
      topBox,
      setup: {
        ratios: [...setup.ratios],
        dividers: [...setup.dividers],
        ...setup.dividersOverride ? { dividersOverride: true } : {},
        columns: setup.columns.map((column) => createTitlePageColumnDirectives(column))
      },
      columns: columns.map((column) => column ? {
        ...column,
        directives: createTitlePageColumnDirectives(column.directives)
      } : null),
      startLine,
      endLine,
      source: sourceLines.join("\n")
    };
  }
  function createJuanNode({
    abbreviation,
    fullName,
    headingParagraph,
    source,
    lineNumber
  }) {
    return {
      type: "Juan",
      abbreviation,
      fullName,
      metadata: createJuanMetadataContext({}, abbreviation, fullName),
      headingParagraph,
      source,
      lineNumber
    };
  }
  function attachTrailingPunctuation(tokens, mark, lineNumber) {
    const previousToken = tokens.at(-1);
    if (!previousToken) {
      throw createSyntaxError(`Punctuation "${mark}" must follow a renderable character.`, lineNumber);
    }
    previousToken.trailingMarks = [...previousToken.trailingMarks ?? [], mark];
  }
  function pushCharacterTokens(tokens, text, type, meta = {}, lineNumber = null) {
    for (const character of Array.from(text)) {
      if (character === " " || character === "	" || character === "\n" || character === "\r") {
        continue;
      }
      if (TRAILING_PUNCTUATION.has(character)) {
        attachTrailingPunctuation(tokens, character, lineNumber);
        continue;
      }
      tokens.push(createTokenDescriptor(type, character, meta));
    }
  }
  function findMatchingDelimiter(sourceText, openIndex, openChar = "{", closeChar = "}") {
    let depth = 0;
    for (let index = openIndex; index < sourceText.length; index += 1) {
      if (isEscaped(sourceText, index)) continue;
      if (sourceText[index] === openChar) depth += 1;
      else if (sourceText[index] === closeChar && --depth === 0) return index;
    }
    return -1;
  }
  function readCommandName(sourceText, startIndex) {
    let index = startIndex;
    while (index < sourceText.length && /[A-Za-z]/.test(sourceText[index])) index += 1;
    return { name: sourceText.slice(startIndex, index), nextIndex: index };
  }
  function parseBracketArgument(sourceText, startIndex) {
    let i = startIndex;
    while (/\s/u.test(sourceText[i] ?? "") && i < sourceText.length) i += 1;
    if (sourceText[i] !== "[") return { value: null, nextIndex: i };
    const closeIndex = findMatchingDelimiter(sourceText, i, "[", "]");
    return closeIndex < 0 ? null : { value: sourceText.slice(i + 1, closeIndex).trim(), nextIndex: closeIndex + 1 };
  }
  function splitTopLevelStatements(sourceText, lineNumber = null) {
    const statements = [];
    let current = "";
    let braceDepth = 0;
    let bracketDepth = 0;
    for (let index = 0; index < sourceText.length; index++) {
      const character = sourceText[index];
      if (isEscaped(sourceText, index)) {
        current += character;
        continue;
      }
      if (character === "{") {
        braceDepth += 1;
        current += character;
        continue;
      }
      if (character === "}") {
        braceDepth = Math.max(0, braceDepth - 1);
        current += character;
        continue;
      }
      if (character === "[") {
        bracketDepth += 1;
        current += character;
        continue;
      }
      if (character === "]") {
        bracketDepth = Math.max(0, bracketDepth - 1);
        current += character;
        continue;
      }
      if (character === ";" && braceDepth === 0 && bracketDepth === 0) {
        throw createSyntaxError('Use "," or a newline instead of ";" to separate directives.', lineNumber);
      }
      if ((character === "," || character === "\n" || character === "\r") && braceDepth === 0 && bracketDepth === 0) {
        const trimmed = current.trim();
        if (trimmed) {
          statements.push(trimmed);
        }
        current = "";
        continue;
      }
      current += character;
    }
    const trailing = current.trim();
    if (trailing) {
      statements.push(trailing);
    }
    return statements;
  }
  function parseRequiredBracedValue(sourceText, lineNumber, label) {
    const trimmed = String(sourceText).trim();
    const argument = parseBraceArgument(trimmed, 0);
    if (!argument || argument.nextIndex !== trimmed.length) {
      throw createSyntaxError(`${label} must use braced content.`, lineNumber);
    }
    return argument.value;
  }
  function readCommandWithOptionalBracketAndBraceArgument(lines, startIndex, commandName) {
    const prefixRe = new RegExp(`^\\s*\\\\${commandName}\\s*`, "u");
    let source = getLineText(lines[startIndex]);
    let cursor = startIndex;
    while (true) {
      const prefixMatch = source.match(prefixRe);
      if (!prefixMatch) {
        throw createSyntaxError(`\\${commandName} must start with \\${commandName}[...]{...}.`, startIndex + 1);
      }
      let argumentStart = prefixMatch[0].length;
      let bracketArgument = null;
      if (source[argumentStart] === "[") {
        bracketArgument = parseBracketArgument(source, argumentStart);
        if (!bracketArgument) {
          cursor += 1;
          if (cursor >= lines.length) {
            throw createSyntaxError(`Missing closing ] for \\${commandName}.`, startIndex + 1);
          }
          source += `
${getLineText(lines[cursor])}`;
          continue;
        }
        argumentStart = bracketArgument.nextIndex;
      }
      while (/\s/u.test(source[argumentStart] || "")) {
        argumentStart += 1;
      }
      const contentArgument = parseBraceArgument(source, argumentStart);
      if (!contentArgument) {
        cursor += 1;
        if (cursor >= lines.length) {
          throw createSyntaxError(`Missing braced content for \\${commandName}.`, startIndex + 1);
        }
        source += `
${getLineText(lines[cursor])}`;
        continue;
      }
      const trailing = source.slice(contentArgument.nextIndex).trim();
      if (["juan", "section", "subsection"].includes(commandName) && trailing.startsWith("{")) {
        throw createSyntaxError(`Use \\${commandName}[short:{...};]{heading} instead of two content arguments.`, startIndex + 1);
      }
      if (commandName === "col" && (bracketArgument == null || trailing.startsWith("{"))) {
        throw createSyntaxError("Use \\col[n]{content} instead of braced column selectors.", startIndex + 1);
      }
      if (trailing) {
        throw createSyntaxError(`\\${commandName} may not contain trailing content after its braced argument.`, cursor + 1);
      }
      return {
        optionalValue: bracketArgument?.value ?? null,
        value: contentArgument.value,
        endIndex: cursor,
        source
      };
    }
  }
  function readTopLevelBracketBlock(lines, startIndex, commandName, allowTrailing = false) {
    const target = SETUP_TARGETS[commandName];
    const commandLabel = target ? `\\setup[${target}]` : `\\${commandName}`;
    const firstLine = getLineText(lines[startIndex]);
    const prefixMatch = firstLine.match(new RegExp(`^\\s*\\\\${commandName}\\[`, "u"));
    if (!prefixMatch) {
      throw createSyntaxError(
        `${commandLabel} must use the form ${commandLabel}[...].`,
        startIndex + 1
      );
    }
    let content = "";
    let cursor = startIndex;
    let lineContent = firstLine.slice(prefixMatch[0].length);
    let depth = 1;
    while (cursor < lines.length) {
      for (let index = 0; index < lineContent.length; index += 1) {
        const character = lineContent[index];
        if (isEscaped(lineContent, index)) {
          content += character;
          continue;
        }
        if (character === "[") {
          depth += 1;
          content += character;
          continue;
        }
        if (character === "]") {
          depth -= 1;
          if (depth === 0) {
            const trailingText = lineContent.slice(index + 1).trim();
            if (trailingText && !allowTrailing) {
              throw createSyntaxError(
                `${commandLabel} may not contain trailing content after ].`,
                cursor + 1
              );
            }
            return {
              content,
              endIndex: cursor,
              ...allowTrailing ? { trailingText } : {}
            };
          }
          content += character;
          continue;
        }
        content += character;
      }
      cursor += 1;
      if (cursor >= lines.length) {
        throw createSyntaxError(`Missing closing ] for ${commandLabel}.`, startIndex + 1);
      }
      content += "\n";
      lineContent = getLineText(lines[cursor]);
    }
    throw createSyntaxError(`Missing closing ] for ${commandLabel}.`, startIndex + 1);
  }
  function parseBraceArgument(sourceText, startIndex) {
    let i = startIndex;
    while (/\s/u.test(sourceText[i] ?? "") && i < sourceText.length) i += 1;
    if (sourceText[i] !== "{") return null;
    const closeIndex = findMatchingDelimiter(sourceText, i, "{", "}");
    return closeIndex < 0 ? null : { value: sourceText.slice(i + 1, closeIndex), nextIndex: closeIndex + 1 };
  }
  function parsePositiveIntegerValue(value, lineNumber, label) {
    if (!/^\d+$/u.test(value)) throw createSyntaxError(`"${label}" must be a positive integer.`, lineNumber);
    const numericValue = Number(value);
    if (numericValue < 1) throw createSyntaxError(`"${label}" must be positive.`, lineNumber);
    return numericValue;
  }
  function parseNonNegativeNumberValue(value, lineNumber, label) {
    if (!/^(?:\d+(?:\.\d+)?|\.\d+)$/u.test(value)) throw createSyntaxError(`"${label}" must be a non-negative number.`, lineNumber);
    return Number(value);
  }
  function parseSignedNumberValue(value, lineNumber, label) {
    if (!/^[+-]?(?:\d+(?:\.\d+)?|\.\d+)$/u.test(value)) throw createSyntaxError(`"${label}" must be a number.`, lineNumber);
    return Number(value);
  }

  // engine/language/units.js
  var PT_PER_INCH = 72;
  var PX_PER_INCH = 96;
  var MM_PER_INCH = 25.4;
  var CM_PER_INCH = 2.54;
  var UNIT_TO_PT = Object.freeze({
    pt: 1,
    mm: PT_PER_INCH / MM_PER_INCH,
    cm: PT_PER_INCH / CM_PER_INCH,
    px: PT_PER_INCH / PX_PER_INCH
  });
  var PT_TO_CSS_PX = PX_PER_INCH / PT_PER_INCH;
  var SUPPORTED_UNIT_REFS = /* @__PURE__ */ new Set([
    "geometry.width",
    "geometry.height",
    "geometry.outerstroke",
    "geometry.dividerstroke",
    "geometry.simplestroke",
    "banxin.width",
    "text.full.size",
    "text.half.size",
    "text.normal.size",
    "text.small.size"
  ]);
  var LENGTH_PATTERN = /^([+-]?(?:\d+(?:\.\d+)?|\.\d+))\s*(pt|mm|cm|px)?$/u;
  var UNIT_REF_PATTERN = /^(\d+(?:\.\d+)?|\.\d+)\s*\.\s*([\p{L}_][\p{L}\p{N}_-]*(?:\.[\p{L}_][\p{L}\p{N}_-]*)*)$/u;
  function parseLengthValue(rawValue, lineNumber, fieldName, options = {}) {
    const { min = null, max = null, positive = false, signed = false } = options;
    const source = String(rawValue).trim();
    const match = source.match(LENGTH_PATTERN);
    if (!match) {
      throw createSyntaxError(`"${fieldName}" must be a length with a unit (e.g. 14pt, 20mm) or 0.`, lineNumber);
    }
    const [, numText, unit] = match;
    if (!signed && (numText.startsWith("+") || numText.startsWith("-"))) {
      throw createSyntaxError(`"${fieldName}" cannot be signed.`, lineNumber);
    }
    const raw = Number(numText);
    if (!Number.isFinite(raw)) {
      throw createSyntaxError(`Invalid "${fieldName}" value "${rawValue}".`, lineNumber);
    }
    if (!unit && raw !== 0) {
      throw createSyntaxError(`"${fieldName}" must include a length unit (e.g. ${numText}pt, ${numText}mm) or be 0.`, lineNumber);
    }
    const pt = raw * UNIT_TO_PT[unit ?? "pt"];
    if (positive && pt <= 0) {
      throw createSyntaxError(`"${fieldName}" must be positive.`, lineNumber);
    }
    if (!signed && pt < 0) {
      throw createSyntaxError(`"${fieldName}" must be non-negative.`, lineNumber);
    }
    if (min != null && pt < min) {
      throw createSyntaxError(`"${fieldName}" must be at least ${min}pt.`, lineNumber);
    }
    if (max != null && pt > max) {
      throw createSyntaxError(`"${fieldName}" must be at most ${max}pt.`, lineNumber);
    }
    return pt;
  }
  function parseLengthOrRefValue(rawValue, lineNumber, fieldName, options = {}) {
    const { allowedRefs = SUPPORTED_UNIT_REFS } = options;
    const source = String(rawValue).trim();
    const refMatch = source.match(UNIT_REF_PATTERN);
    if (refMatch) {
      const factor = Number(refMatch[1]);
      const target = refMatch[2];
      if (!allowedRefs.has(target)) {
        throw createSyntaxError(`Unknown unit reference ".${target}" in "${fieldName}".`, lineNumber);
      }
      if (!Number.isFinite(factor) || factor <= 0) {
        throw createSyntaxError(`Unit reference factor in "${fieldName}" must be positive.`, lineNumber);
      }
      return { target, factor };
    }
    return parseLengthValue(source, lineNumber, fieldName, options);
  }
  function formatLengthPt(pt) {
    if (!Number.isFinite(pt)) return "(unset)";
    const rounded = Number(pt.toFixed(4));
    return `${rounded}pt`;
  }
  function resolveUnitReferenceValue(ref, env = {}) {
    if (typeof ref === "number") return ref;
    if (!ref || typeof ref !== "object") return null;
    const { target, factor } = ref;
    const frame = env.context?.frame ?? env.frame ?? env.geometry?.frame ?? {};
    const token = env.context?.token ?? {};
    const banxinWidth = env.banxinWidth ?? env.banxinSetup?.width ?? null;
    const baseMap = {
      "geometry.width": frame.width ?? null,
      "geometry.height": frame.height ?? null,
      "geometry.outerstroke": frame.outerStrokeWidth ?? 4,
      "geometry.dividerstroke": frame.dividerStrokeWidth ?? 1,
      "geometry.simplestroke": frame.simpleStrokeWidth ?? 1.5,
      "banxin.width": banxinWidth,
      "text.full.size": env.textSetup?.full?.size ?? token.fullCjkFontSize ?? 25,
      "text.half.size": env.textSetup?.half?.size ?? token.halfCjkFontSize ?? 25,
      "text.normal.size": env.textSetup?.normal?.size ?? token.fullCjkFontSize ?? 25,
      "text.small.size": env.textSetup?.small?.size ?? token.fullSmallCjkFontSize ?? 25
    };
    const base = baseMap[target];
    return Number.isFinite(base) ? base * factor : null;
  }

  // engine/language/directive_parser.js
  var NUMBER_PATTERN = /^(?:\d+(?:\.\d+)?|\.\d+)$/u;
  var SIGNED_NUMBER_PATTERN = /^[+-]?(?:\d+(?:\.\d+)?|\.\d+)$/u;
  var DOTTED_IDENT_PATTERN = /^\.([\p{L}_][\p{L}\p{N}_-]*)$/u;
  function parseDirectiveBlock(sourceText, schema, lineNumber, label, options = {}) {
    const {
      allowEmpty = false,
      initial = () => ({}),
      indexedBlocks = [],
      validate = null
    } = options;
    const parts = splitTopLevelStatements(sourceText, lineNumber);
    if (!parts.length && !allowEmpty) {
      throw createSyntaxError(`${label} requires at least one directive.`, lineNumber);
    }
    const out = typeof initial === "function" ? initial() : { ...initial };
    const seen = /* @__PURE__ */ new Set();
    const seenExplicitBlocks = /* @__PURE__ */ new Set();
    const groupedBlocks = /* @__PURE__ */ new Map();
    for (const entry of parts) {
      let matchedIndexed = false;
      for (const indexed of indexedBlocks) {
        const m = entry.match(indexed.pattern);
        if (m) {
          const seenKey = indexed.seenKey(m);
          if (seen.has(seenKey)) {
            throw createSyntaxError(`Duplicate "${indexed.label(m)}" directive in ${label}.`, lineNumber);
          }
          seen.add(seenKey);
          indexed.apply(m, out, lineNumber);
          matchedIndexed = true;
          break;
        }
      }
      if (matchedIndexed) continue;
      const dottedMatch = entry.match(/^([a-zA-Z][a-zA-Z0-9-]*)\.([\s\S]+)$/u);
      if (dottedMatch) {
        const [, head, rest] = dottedMatch;
        const spec = schema[head];
        if (!spec?.block) {
          throw createSyntaxError(`Unknown ${label} directive "${entry}".`, lineNumber);
        }
        if (!groupedBlocks.has(head)) groupedBlocks.set(head, []);
        groupedBlocks.get(head).push(rest.trim());
        continue;
      }
      const blockMatch = entry.match(/^([a-zA-Z][a-zA-Z0-9-]*)\s*\[([\s\S]*)\]$/u);
      if (blockMatch) {
        const [, key, content] = blockMatch;
        const spec = schema[key];
        if (!spec?.block) {
          throw createSyntaxError(`Unknown ${label} directive "${entry}".`, lineNumber);
        }
        const seenKey = spec.seenKey ?? spec.target ?? key;
        if (seenExplicitBlocks.has(seenKey)) {
          throw createSyntaxError(`Duplicate "${key}" block in ${label}.`, lineNumber);
        }
        seenExplicitBlocks.add(seenKey);
        if (!groupedBlocks.has(key)) groupedBlocks.set(key, []);
        groupedBlocks.get(key).push(content);
        continue;
      }
      const kvMatch = entry.match(/^([a-zA-Z][a-zA-Z0-9-]*)\s*:\s*([\s\S]+)$/u);
      if (kvMatch) {
        const [, key, rawValue] = kvMatch;
        const spec = schema[key];
        if (spec && !spec.block) {
          const seenKey = spec.seenKey ?? spec.target ?? key;
          if (seen.has(seenKey)) {
            throw createSyntaxError(`Duplicate "${key}" directive in ${label}.`, lineNumber);
          }
          seen.add(seenKey);
          const value = rawValue.trim();
          if (spec.apply) {
            spec.apply(value, out, lineNumber, key);
          } else {
            out[spec.target ?? key] = spec.parse(value, lineNumber, key);
          }
          continue;
        }
      }
      throw createSyntaxError(`Unknown ${label} directive "${entry}".`, lineNumber);
    }
    for (const [key, fragments] of groupedBlocks.entries()) {
      const spec = schema[key];
      const combined = fragments.join("\n");
      if (spec.apply) {
        spec.apply(combined, out, lineNumber, key);
      } else {
        out[spec.target ?? key] = spec.parse(combined, lineNumber, key);
      }
    }
    if (validate) {
      validate(out, lineNumber);
    }
    return out;
  }
  function intField({ min = null, max = null, positive = false, signed = false, target = null } = {}) {
    return {
      target,
      parse(value, lineNumber, key) {
        const pattern = signed ? /^[+-]?\d+$/u : /^\d+$/u;
        if (!pattern.test(value)) {
          throw createSyntaxError(`"${key}" must be an integer.`, lineNumber);
        }
        const n = positive ? parsePositiveIntegerValue(value, lineNumber, key) : Number(value);
        if (!Number.isSafeInteger(n)) {
          throw createSyntaxError(`"${key}" must be an integer.`, lineNumber);
        }
        if (min != null && n < min) {
          throw createSyntaxError(
            max != null ? `"${key}" must be between ${min} and ${max}.` : `"${key}" must be at least ${min}.`,
            lineNumber
          );
        }
        if (max != null && n > max) {
          throw createSyntaxError(`"${key}" must be between ${min} and ${max}.`, lineNumber);
        }
        return n;
      }
    };
  }
  function numberField({ min = null, max = null, positive = false, signed = false, target = null } = {}) {
    return {
      target,
      parse(value, lineNumber, key) {
        const pattern = signed ? SIGNED_NUMBER_PATTERN : NUMBER_PATTERN;
        if (!pattern.test(value)) {
          throw createSyntaxError(`"${key}" must be a number.`, lineNumber);
        }
        const n = signed ? parseSignedNumberValue(value, lineNumber, key) : parseNonNegativeNumberValue(value, lineNumber, key);
        if (positive && n <= 0) {
          throw createSyntaxError(`"${key}" must be positive.`, lineNumber);
        }
        if (min != null && n < min) {
          throw createSyntaxError(`"${key}" must be at least ${min}.`, lineNumber);
        }
        if (max != null && n > max) {
          throw createSyntaxError(`"${key}" must be at most ${max}.`, lineNumber);
        }
        return n;
      }
    };
  }
  function lengthField({ min = null, max = null, positive = false, signed = false, target = null, allowRef = false, allowedRefs = void 0 } = {}) {
    return {
      target,
      parse(value, lineNumber, key) {
        const opts = { min, max, positive, signed, ...allowedRefs ? { allowedRefs } : {} };
        return allowRef ? parseLengthOrRefValue(value, lineNumber, key, opts) : parseLengthValue(value, lineNumber, key, opts);
      }
    };
  }
  function enumField(values, { target = null, map = null } = {}) {
    const allowed = new Set(values);
    return {
      target,
      parse(value, lineNumber, key) {
        if (!value.startsWith(".") || !allowed.has(value.slice(1))) {
          throw createSyntaxError(`Invalid "${key}" value "${value}".`, lineNumber);
        }
        const name = value.slice(1);
        return map ? map(name) : name;
      }
    };
  }
  function boolField({ target = null } = {}) {
    return {
      target,
      parse(value, lineNumber, key) {
        if (value !== "true" && value !== "false") {
          throw createSyntaxError(`"${key}" must be true or false.`, lineNumber);
        }
        return value === "true";
      }
    };
  }
  function dottedIdentField({ target = null } = {}) {
    return {
      target,
      parse(value, lineNumber, key) {
        const match = value.match(DOTTED_IDENT_PATTERN);
        if (!match) {
          throw createSyntaxError(`"${key}" requires a named choice such as .songke.`, lineNumber);
        }
        return match[1];
      }
    };
  }
  function bracedTextField({ target = null, validate = null } = {}) {
    return {
      target,
      parse(value, lineNumber, key) {
        const parsed = parseRequiredBracedValue(value, lineNumber, key);
        if (validate) validate(parsed, lineNumber);
        return parsed;
      }
    };
  }
  function blockField(parseFn, { target = null, apply = null } = {}) {
    return {
      block: true,
      target,
      parse: parseFn,
      apply
    };
  }

  // engine/layout/defaults.js
  var DEFAULT_GRID_CONFIG = Object.freeze({
    cellHeight: 25,
    cellWidth: 19,
    majorColumnCount: 7,
    rowCount: 14,
    reserveRows: 3,
    reserveRowPlacement: "outside"
  });
  var REVERSE_ROW_LIMITS = Object.freeze({
    min: 0,
    max: 3
  });
  var DEFAULT_LAYOUT_CONFIG = Object.freeze({
    leafMarginTop: 72,
    leafMarginBottom: 28,
    leafMarginSide: 28,
    itemBackground: "#ffffff"
  });
  var DEFAULT_TOKEN_STYLE_CONFIG = Object.freeze({
    fullTextFont: "ouyang",
    fullSmallTextFont: "ouyang",
    halfTextFont: "fangsong",
    halfSmallTextFont: "fangsong",
    fullCjkFontSize: 25,
    fullSmallCjkFontSize: 25,
    halfCjkFontSize: 25,
    halfSmallCjkFontSize: 25,
    latinFontWeight: 600,
    fullCjkFontWeight: 400,
    halfCjkFontWeight: 400,
    halfCjkScaleX: 0.68,
    textShadowOffsetY: 1,
    fullPunctuationXRatio: 0.86,
    halfPunctuationXRatio: 0.86,
    fullPunctuationYRatio: 1,
    halfPunctuationYRatio: 1,
    fullPunctuationSizeRatio: 1,
    halfPunctuationSizeRatio: 1,
    fullPunctuationDisplay: true,
    halfPunctuationDisplay: true,
    fullAnnotationXRatio: 0.86,
    halfAnnotationXRatio: 0.86,
    fullAnnotationYRatio: 0.5,
    halfAnnotationYRatio: 0.5,
    fullAnnotationSizeRatio: 1,
    halfAnnotationSizeRatio: 1,
    fullAnnotationBoxWidthRatio: 0.9,
    halfAnnotationBoxWidthRatio: 0.9,
    fullAnnotationLeftXRatio: 0.14,
    halfAnnotationLeftXRatio: 0.14,
    fullAnnotationRightXRatio: 0.86,
    halfAnnotationRightXRatio: 0.86,
    fullAnnotationLineWidth: 1.2,
    halfAnnotationLineWidth: 0.9,
    fullAnnotationCenterSizeRatio: 0.9,
    halfAnnotationCenterSizeRatio: 0.9,
    fullAnnotationCenterOpacity: 0.5,
    halfAnnotationCenterOpacity: 0.5,
    fullAnnotationCornerX: Object.freeze({ mode: "pt", value: 10 }),
    fullAnnotationCornerY: Object.freeze({ mode: "pt", value: 10 }),
    halfAnnotationCornerX: Object.freeze({ mode: "pt", value: 7.5 }),
    halfAnnotationCornerY: Object.freeze({ mode: "pt", value: 10 }),
    fullAnnotationCornerSizeRatio: 0.85,
    halfAnnotationCornerSizeRatio: 0.85,
    fullAnnotationStack: "center",
    halfAnnotationStack: "center",
    fullAnnotationStackGap: 1.5,
    halfAnnotationStackGap: 0.75,
    trailingMarkGap: 1
  });
  var DEFAULT_BANXIN_SETUP = Object.freeze({
    ratios: [2, 4, 2],
    parts: [
      {
        tail: "none",
        full: "",
        both: "",
        left: "",
        right: ""
      },
      {
        tail: "top:black,bottom:black",
        full: "",
        both: "",
        left: "",
        right: ""
      },
      {
        tail: "none",
        full: "",
        both: "",
        left: "",
        right: ""
      }
    ]
  });
  var DEFAULT_FRAME_STYLE_CONFIG = Object.freeze({
    ruleColor: null,
    showDividers: true,
    borderStyle: "all",
    borderGap: 3.5,
    outerStrokeWidth: 4,
    dividerStrokeWidth: 1,
    simpleStrokeWidth: 1.25,
    contentTopGap: 0,
    contentBottomGap: 0
  });

  // engine/language/preamble_parsers.js
  var PARLAYOUT_SCHEMA = {
    valign: enumField(["top", "bottom"], { target: "rightAlign", map: (v) => v === "bottom" }),
    top: intField({ signed: true, target: "topIndent" }),
    "first-indent": intField({ min: 0, target: "firstIndent" }),
    "hanging-add": intField({ min: 0, target: "hangingAdd" }),
    bottom: intField({ min: 0, target: "bottomIndent" })
  };
  function parseParlayoutDirectives(sourceText, lineNumber, commandLabel = "\\parlayout[...]") {
    return parseDirectiveBlock(sourceText, PARLAYOUT_SCHEMA, lineNumber, commandLabel);
  }
  var PARLAYOUT_REF_RE = /^\.([\p{L}_][\p{L}\p{N}_-]*)$/u;
  function parseParlayoutUsage(sourceText, lineNumber, { parlayoutStyles = {}, activePlacement = {} } = {}) {
    const statements = splitTopLevelStatements(sourceText);
    if (!statements.length) {
      return parseParlayoutDirectives(sourceText, lineNumber, "\\parlayout[...]");
    }
    const firstMatch = statements[0].trim().match(PARLAYOUT_REF_RE);
    if (!firstMatch) {
      return {
        ...activePlacement,
        ...parseParlayoutDirectives(sourceText, lineNumber, "\\parlayout[...]")
      };
    }
    const presetName = firstMatch[1];
    let base;
    if (presetName === "default") {
      base = {};
    } else if (Object.hasOwn(parlayoutStyles, presetName)) {
      base = { ...parlayoutStyles[presetName] };
    } else {
      throw createSyntaxError(`Unknown parlayout preset ".${presetName}".`, lineNumber);
    }
    if (statements.length === 1) {
      return base;
    }
    const rest = statements.slice(1).join(", ");
    return {
      ...base,
      ...parseParlayoutDirectives(rest, lineNumber, "\\parlayout[...]")
    };
  }
  var GRID_SCHEMA = {
    cols: intField({ positive: true, target: "majorColumnCount" }),
    rows: intField({ positive: true, target: "rowCount" }),
    reservedrows: intField({ min: REVERSE_ROW_LIMITS.min, max: REVERSE_ROW_LIMITS.max, target: "reserveRows" })
  };
  function parseFrameColor(value, lineNumber) {
    if (value === ".black") return "#000000";
    if (value === ".red") return "#7c1823";
    const match = value.match(/^(rgb|cmyk)\[([^\[\]]+)\]$/u);
    if (match) {
      const components = match[2].split(",").map((part) => part.trim());
      const limit = match[1] === "rgb" ? 255 : 100;
      if (components.length === (match[1] === "rgb" ? 3 : 4) && components.every((part) => /^(?:\d+(?:\.\d+)?|\.\d+)$/u.test(part) && Number(part) <= limit)) {
        let channels = components.map(Number);
        if (match[1] === "cmyk") {
          const [c, m, y, k] = channels.map((channel) => channel / 100);
          channels = [c, m, y].map((channel) => 255 * (1 - channel) * (1 - k));
        }
        return "#" + channels.map((channel) => Math.round(channel).toString(16).padStart(2, "0")).join("");
      }
    }
    throw createSyntaxError("Color must be .black, .red, rgb[r,g,b] (0\u2013255), or cmyk[c,m,y,k] (0\u2013100).", lineNumber);
  }
  var GEOMETRY_FRAME_SCHEMA = {
    rulecolor: { target: "ruleColor", parse: (v, ln) => parseFrameColor(v, ln) },
    borderstyle: enumField(["all", "sides", "single"], { target: "borderStyle" }),
    width: lengthField({ positive: true }),
    height: lengthField({ positive: true }),
    bordergap: lengthField({ target: "borderGap", allowRef: true }),
    outerstroke: lengthField({ positive: true, target: "outerStrokeWidth", allowRef: true }),
    dividerstroke: lengthField({ positive: true, target: "dividerStrokeWidth", allowRef: true }),
    simplestroke: lengthField({ positive: true, target: "simpleStrokeWidth", allowRef: true }),
    topgap: lengthField({ target: "contentTopGap", allowRef: true }),
    bottomgap: lengthField({ target: "contentBottomGap", allowRef: true }),
    margintop: lengthField({ target: "leafMarginTop" }),
    marginbottom: lengthField({ target: "leafMarginBottom" }),
    marginside: lengthField({ target: "leafMarginSide" })
  };
  function parseGeometryFrameDirectives(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, GEOMETRY_FRAME_SCHEMA, lineNumber, "geometry frame");
  }
  function parseVerticalBoundsEntryKey(rawKey, lineNumber) {
    const key = rawKey.trim().startsWith("{") ? parseRequiredBracedValue(rawKey.trim(), lineNumber, "verticalbounds") : rawKey.trim();
    const chars = Array.from(key);
    if (chars.length !== 1 || /[\uD800-\uDFFF]/u.test(key)) {
      throw createSyntaxError("verticalbounds keys must be single Unicode characters.", lineNumber);
    }
    return key;
  }
  function parseVerticalBoundsSetup(sourceText, lineNumber) {
    const bounds2 = {};
    for (const rule of splitTopLevelStatements(sourceText)) {
      const blockMatch = rule.match(/^([^\[:]+?)\s*\[(.*)\]$/su);
      if (blockMatch) {
        const char2 = parseVerticalBoundsEntryKey(blockMatch[1], lineNumber);
        if (Object.hasOwn(bounds2, char2)) {
          throw createSyntaxError(`Duplicate verticalbounds entry for "${char2}".`, lineNumber);
        }
        const trim = { top: 0, bottom: 0 };
        const trimSeen = /* @__PURE__ */ new Set();
        for (const item of splitTopLevelStatements(blockMatch[2])) {
          const kv = item.match(/^(top|bottom)\s*:\s*(-?(?:\d+(?:\.\d+)?|\.\d+))$/u);
          if (!kv) {
            throw createSyntaxError(`Unknown verticalbounds trim directive "${item}".`, lineNumber);
          }
          if (trimSeen.has(kv[1])) {
            throw createSyntaxError(`Duplicate "${kv[1]}" in verticalbounds for "${char2}".`, lineNumber);
          }
          trimSeen.add(kv[1]);
          trim[kv[1]] = Number(kv[2]);
        }
        if (!trimSeen.size) {
          throw createSyntaxError(`verticalbounds block for "${char2}" requires top or bottom.`, lineNumber);
        }
        Object.defineProperty(bounds2, char2, { value: { mode: "trim", ...trim }, enumerable: true });
        continue;
      }
      const kvMatch = rule.match(/^([^:]+?)\s*:\s*([+-])?((?:\d+(?:\.\d+)?|\.\d+))$/u);
      if (!kvMatch) {
        throw createSyntaxError(`Invalid verticalbounds rule "${rule}".`, lineNumber);
      }
      const char = parseVerticalBoundsEntryKey(kvMatch[1], lineNumber);
      if (Object.hasOwn(bounds2, char)) {
        throw createSyntaxError(`Duplicate verticalbounds entry for "${char}".`, lineNumber);
      }
      const sign = kvMatch[2];
      const num = Number(kvMatch[3]);
      if (sign) {
        const value = sign === "-" ? -num : num;
        Object.defineProperty(bounds2, char, { value: { mode: "delta", value }, enumerable: true });
      } else {
        if (num <= 0) {
          throw createSyntaxError(`verticalbounds fixed height for "${char}" must be positive.`, lineNumber);
        }
        Object.defineProperty(bounds2, char, { value: { mode: "fixed", value: num }, enumerable: true });
      }
    }
    if (!Object.keys(bounds2).length) {
      throw createSyntaxError("verticalbounds requires at least one character rule.", lineNumber);
    }
    return bounds2;
  }
  function parseSubstitutionsRules(sourceText, lineNumber, { baseOffset = 0 } = {}) {
    const substitutions = {};
    const substitutionLines = {};
    const lineAtOffset = (offset) => offset >= 0 ? lineNumber + sourceText.slice(0, offset).split("\n").length - 1 : lineNumber;
    let ruleFrom = baseOffset;
    for (const rule of splitTopLevelStatements(sourceText, lineNumber)) {
      const ruleOffset = sourceText.indexOf(rule, ruleFrom);
      if (ruleOffset >= 0) ruleFrom = ruleOffset + rule.length;
      const ruleLine = lineAtOffset(ruleOffset);
      const pair = rule.match(/^\{([^{}]*)\}\s*:\s*\{([^{}]*)\}$/u);
      const scalar = (value) => Array.from(value).length === 1 && !/[\uD800-\uDFFF]/u.test(value);
      if (!pair || !scalar(pair[1]) || !scalar(pair[2]) || pair[1] === pair[2]) {
        throw createSyntaxError("Substitutions require distinct single Unicode characters: {\u7232}: {\u70BA}.", ruleLine);
      }
      if (Object.hasOwn(substitutions, pair[1])) {
        throw createSyntaxError(`Duplicate substitution for "${pair[1]}".`, ruleLine);
      }
      Object.defineProperty(substitutions, pair[1], { value: pair[2], enumerable: true });
      substitutionLines[pair[1]] = ruleLine;
    }
    if (!Object.keys(substitutions).length) {
      throw createSyntaxError("Substitutions require at least one mapping.", lineNumber);
    }
    return { substitutions, substitutionLines };
  }
  function parseFontGlobalSetup(sourceText, lineNumber) {
    const entries = splitTopLevelStatements(sourceText, lineNumber);
    if (!entries.length) {
      throw createSyntaxError("\\setup[font][...] requires opticalcorrection or substitutions[...].", lineNumber);
    }
    let opticalCorrection = null;
    let substitutions = null;
    let substitutionLines = null;
    for (const entry of entries) {
      const ocMatch = entry.match(/^opticalcorrection\s*:\s*(.*)$/su);
      if (ocMatch) {
        if (opticalCorrection !== null) {
          throw createSyntaxError("Duplicate opticalcorrection in \\setup[font].", lineNumber);
        }
        const val = ocMatch[1].trim();
        if (!/^(true|false)$/u.test(val)) {
          throw createSyntaxError("opticalcorrection requires true or false.", lineNumber);
        }
        opticalCorrection = val === "true";
        continue;
      }
      const subMatch = entry.match(/^substitutions\s*\[(.*)\]$/su);
      if (subMatch) {
        if (substitutions !== null) {
          throw createSyntaxError("Duplicate substitutions block in \\setup[font].", lineNumber);
        }
        const subOffset = sourceText.indexOf(subMatch[1]);
        const subStartLine = subOffset >= 0 ? lineNumber + sourceText.slice(0, subOffset).split("\n").length - 1 : lineNumber;
        const parsed = parseSubstitutionsRules(subMatch[1], subStartLine);
        substitutions = parsed.substitutions;
        substitutionLines = parsed.substitutionLines;
        continue;
      }
      const aliasMatch = entry.match(/^([\p{L}_][\p{L}\p{N}_-]*)\s*\[.*\]$/su);
      if (aliasMatch) {
        throw createSyntaxError(`Use \\setup[font][${aliasMatch[1]}][...] to register font "${aliasMatch[1]}".`, lineNumber);
      }
      throw createSyntaxError(`Unknown \\setup[font] directive "${entry}".`, lineNumber);
    }
    return { opticalCorrection, substitutions, substitutionLines };
  }
  function parseNamedFontSetup(alias, sourceText, lineNumber, defaultOpticalCorrection = false) {
    const font = { opticalCorrection: defaultOpticalCorrection };
    const seen = /* @__PURE__ */ new Set();
    for (const part of splitTopLevelStatements(sourceText, lineNumber)) {
      const substitutions = part.match(/^substitutions\s*\[(.*)\]$/su);
      if (substitutions) {
        throw createSyntaxError("Move substitutions[...] to an unnamed \\setup[font][substitutions[...]] block (shared across all fonts).", lineNumber);
      }
      const verticalBounds = part.match(/^verticalbounds\s*\[(.*)\]$/su);
      if (verticalBounds) {
        if (seen.has("verticalbounds")) throw createSyntaxError("Duplicate font verticalbounds.", lineNumber);
        seen.add("verticalbounds");
        font.verticalBounds = parseVerticalBoundsSetup(verticalBounds[1], lineNumber);
        continue;
      }
      const directive = part.match(/^(file|installed|face|opticalcorrection)\s*:\s*(.*)$/su);
      if (!directive) throw createSyntaxError(`Unknown font directive "${part}".`, lineNumber);
      const [, key, value] = directive;
      if (seen.has(key)) throw createSyntaxError(`Duplicate font directive "${key}".`, lineNumber);
      seen.add(key);
      if (key === "file" || key === "installed") {
        font[key] = parseRequiredBracedValue(value, lineNumber, key).trim();
        if (!font[key]) throw createSyntaxError(`Empty font ${key}.`, lineNumber);
      } else if (key === "face") {
        if (!/^\d+$/u.test(value)) throw createSyntaxError("Font face must be a non-negative integer.", lineNumber);
        font.face = Number(value);
        if (!Number.isSafeInteger(font.face)) throw createSyntaxError("Invalid font face index.", lineNumber);
      } else {
        if (!/^(true|false)$/u.test(value)) throw createSyntaxError("opticalcorrection requires true or false.", lineNumber);
        font.opticalCorrection = value === "true";
        Object.defineProperty(font, "explicitOpticalCorrection", { value: true, enumerable: false });
      }
    }
    if (Boolean(font.file) === Boolean(font.installed)) {
      throw createSyntaxError(`Font "${alias}" requires either file or installed.`, lineNumber);
    }
    if (font.installed && font.face != null) {
      throw createSyntaxError("Installed fonts select their face by PostScript name; omit face.", lineNumber);
    }
    Object.defineProperty(font, "lineNumber", { value: lineNumber, enumerable: false });
    return font;
  }
  function isFontSetupLine(rawLine) {
    return /^\s*\\fontsetup\[/u.test(rawLine);
  }
  function expandTextFont(text, variants) {
    if (text.font == null) return text;
    const font = text.font;
    delete text.font;
    for (const variant of variants) text[variant] = { font, ...text[variant] };
    return text;
  }
  var TEXT_VARIANT_SCHEMA = {
    font: dottedIdentField(),
    size: lengthField({ positive: true, allowRef: true })
  };
  function applyTextVariant(variant, sizeKey) {
    return blockField(null, {
      target: sizeKey,
      apply(content, out, lineNumber) {
        const settings = parseDirectiveBlock(content, TEXT_VARIANT_SCHEMA, lineNumber, `text ${variant}`);
        out[variant] = settings;
        if (settings.size != null) out[sizeKey] = settings.size;
      }
    });
  }
  var MARK_STYLE_SCHEMA = (yMax = 1) => ({
    x: numberField({ max: 1 }),
    y: numberField({ max: yMax }),
    size: numberField({ positive: true })
  });
  var PUNCTUATION_STYLE_SCHEMA = {
    ...MARK_STYLE_SCHEMA(1.2),
    display: boolField()
  };
  var cornerOffsetField = () => ({
    type: "scalar",
    parse(val, ln) {
      const trimmed = String(val ?? "").trim();
      if (/^(?:\d+(?:\.\d+)?|\.\d+)$/u.test(trimmed)) {
        const n = Number(trimmed);
        if (!(n >= 0 && n <= 1)) {
          throw createSyntaxError(`Corner ratio offset "${trimmed}" must be between 0 and 1.`, ln);
        }
        return { mode: "ratio", value: n };
      }
      const pt = parseLengthValue(trimmed, ln, { min: 0 });
      return { mode: "pt", value: pt };
    }
  });
  var CORNER_ANNOTATION_SCHEMA = {
    x: cornerOffsetField(),
    y: cornerOffsetField(),
    size: numberField({ positive: true })
  };
  var ANNOTATION_STYLE_SCHEMA = {
    ...MARK_STYLE_SCHEMA(1),
    boxwidth: numberField({ positive: true, max: 1 }),
    leftx: numberField({ min: 0, max: 1 }),
    rightx: numberField({ min: 0, max: 1 }),
    linewidth: lengthField({ positive: true }),
    centersize: numberField({ positive: true, max: 2 }),
    centeropacity: numberField({ min: 0, max: 1 }),
    stack: enumField(["center", "below"]),
    stackgap: lengthField({ min: 0 }),
    corner: blockField((content, ln) => parseDirectiveBlock(content, CORNER_ANNOTATION_SCHEMA, ln, "text annotation corner"))
  };
  var TEXT_KIND_SCHEMA = {
    font: dottedIdentField(),
    punctuation: blockField((content, ln) => parseDirectiveBlock(content, PUNCTUATION_STYLE_SCHEMA, ln, "text punctuation")),
    annotation: blockField((content, ln) => parseDirectiveBlock(content, ANNOTATION_STYLE_SCHEMA, ln, "text annotation")),
    normal: applyTextVariant("normal", "cjk"),
    small: applyTextVariant("small", "smallCjk")
  };
  function parseTextKindDirectives(sourceText, lineNumber, kind) {
    const textSize = parseDirectiveBlock(sourceText, TEXT_KIND_SCHEMA, lineNumber, `layout text ${kind}[...]`);
    return expandTextFont(textSize, ["normal", "small"]);
  }
  var TEXT_DIRECTIVES_SCHEMA = {
    font: dottedIdentField(),
    punctuation: blockField((content, ln) => parseDirectiveBlock(content, PUNCTUATION_STYLE_SCHEMA, ln, "text punctuation")),
    annotation: blockField((content, ln) => parseDirectiveBlock(content, ANNOTATION_STYLE_SCHEMA, ln, "text annotation")),
    full: blockField((content, ln) => parseTextKindDirectives(content, ln, "full")),
    half: blockField((content, ln) => parseTextKindDirectives(content, ln, "half"))
  };
  function parseTextDirectives(sourceText, lineNumber) {
    const text = parseDirectiveBlock(sourceText, TEXT_DIRECTIVES_SCHEMA, lineNumber, "layout text[...]");
    if (text.font != null) {
      const font = text.font;
      delete text.font;
      for (const kind of ["full", "half"]) {
        text[kind] ??= {};
        for (const variant of ["normal", "small"]) {
          text[kind][variant] = { font, ...text[kind][variant] };
        }
      }
    }
    for (const group of ["punctuation", "annotation"]) {
      if (text[group] != null) {
        const shared = text[group];
        delete text[group];
        for (const kind of ["full", "half"]) {
          text[kind] ??= {};
          text[kind][group] = { ...shared, ...text[kind][group] };
        }
      }
    }
    return text;
  }
  var GEOMETRY_FRAME_TOP_SCHEMA = Object.fromEntries(
    Object.entries(GEOMETRY_FRAME_SCHEMA).map(([key, field]) => [
      key,
      {
        apply(value, out, ln) {
          const parsed = parseDirectiveBlock(`${key}:${value}`, { [key]: field }, ln, "\\setup[geometry][...]");
          out.frame = { ...out.frame, ...parsed };
        }
      }
    ])
  );
  var GEOMETRY_SCHEMA = {
    ...GEOMETRY_FRAME_TOP_SCHEMA,
    frame: blockField(parseGeometryFrameDirectives)
  };
  function parseGeometryDirectives(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, GEOMETRY_SCHEMA, lineNumber, "\\setup[geometry][...]", {
      initial: createGeometry
    });
  }
  function isGeometryLine(rawLine) {
    return /^\s*\\geometry\[/u.test(rawLine);
  }
  function parseGeometryBlock(lines, startIndex) {
    const block = readTopLevelBracketBlock(lines, startIndex, "geometry");
    return {
      geometry: parseGeometryDirectives(block.content, startIndex + 1),
      endIndex: block.endIndex
    };
  }
  function parseMetadataDirectives(sourceText, lineNumber) {
    const parts = splitTopLevelStatements(sourceText);
    if (!parts.length) {
      throw createSyntaxError("\\setup[metadata][...] requires at least one entry.", lineNumber);
    }
    const metadata = createMetadata();
    for (const part of parts) {
      const separatorIndex = part.indexOf(":");
      if (separatorIndex <= 0) {
        throw createSyntaxError(`Invalid metadata entry "${part}".`, lineNumber);
      }
      const key = part.slice(0, separatorIndex).trim();
      const value = part.slice(separatorIndex + 1).trim();
      if (!/^[A-Za-z][A-Za-z0-9-]*$/u.test(key)) {
        throw createSyntaxError(`Invalid metadata key "${key}".`, lineNumber);
      }
      if (Object.hasOwn(metadata, key)) {
        throw createSyntaxError(`Duplicate metadata key "${key}".`, lineNumber);
      }
      metadata[key] = parseRequiredBracedValue(value, lineNumber, `metadata ${key}`);
    }
    return metadata;
  }
  function isMetadataLine(rawLine) {
    return /^\s*\\metadata\[/u.test(rawLine);
  }
  function parseMetadataBlock(lines, startIndex) {
    const block = readTopLevelBracketBlock(lines, startIndex, "metadata");
    return {
      metadata: parseMetadataDirectives(block.content, startIndex + 1),
      endIndex: block.endIndex
    };
  }
  function inheritSettings(base, override) {
    const result = structuredClone(base ?? {});
    for (const [key, value] of Object.entries(override ?? {})) {
      if (value == null) continue;
      result[key] = typeof value === "object" && !Array.isArray(value) ? inheritSettings(result[key], value) : value;
    }
    return result;
  }
  function readLayoutSetup(lines, index) {
    const first = getLineText(lines[index]);
    const named = first.match(/^\s*\\layoutsetup\[([\p{L}_][\p{L}\p{N}_-]*)\]\s*\[/u);
    const input = [...lines];
    if (named) input[index] = { text: first.replace(named[0], "\\layoutsetup[") };
    return { ...readTopLevelBracketBlock(input, index, "layoutsetup"), name: named?.[1] ?? null };
  }
  var LAYOUT_GRID_SCHEMA = {
    ...GRID_SCHEMA,
    reserverowplacement: enumField(["inside", "outside"], { target: "reserveRowPlacement" }),
    borderfromreserverows: boolField({ target: "borderFromReserveRows" })
  };
  var LAYOUT_SETUP_SCHEMA = {
    dualcolpadding: lengthField({ target: "dualcolPadding", allowRef: true }),
    dualcolgap: lengthField({ target: "dualcolGap", allowRef: true }),
    dividers: boolField({ target: "showDividers" }),
    grid: blockField((content, ln) => parseDirectiveBlock(content, LAYOUT_GRID_SCHEMA, ln, "layout grid")),
    text: blockField(parseTextDirectives),
    format: enumField(["folio", "page"]),
    leaffmt: enumField(["full", "shorthand"])
  };
  function parseLayoutSetup(source, lineNumber, named = false) {
    return parseDirectiveBlock(source, LAYOUT_SETUP_SCHEMA, lineNumber, "\\setup[layout]", {
      validate(out, ln) {
        if (named && out.format != null) {
          throw createSyntaxError('Named layout setups may not specify "format".', ln);
        }
      }
    });
  }
  function projectPreambleSource(sourceText) {
    const lines = normalizeTextDocumentLines(sourceText), output = [];
    for (let i = 0; i < lines.length; i++) {
      const raw = lines[i].text;
      if (!raw.trim()) {
        output.push(lines[i].originalText);
        continue;
      }
      if (/^\s*\\layoutsetup\[/u.test(raw)) {
        const block = readLayoutSetup(lines, i);
        output.push(...lines.slice(i, block.endIndex + 1).map((l) => l.originalText));
        i = block.endIndex;
        continue;
      }
      const match = raw.match(/^\s*\\(fontsetup|geometry|metadata|banxinsetup|fishtailsetup|titlepagesetup|sectionsetup|subsectionsetup|profilesetup|meipisetup|sidetextsetup|sidenotesetup)\[/u);
      if (match) {
        const isNamedTarget = /^(?:fontsetup|banxinsetup|fishtailsetup|sectionsetup|subsectionsetup|profilesetup|meipisetup|sidetextsetup|sidenotesetup)$/u.test(match[1]);
        const block = isNamedTarget ? readNamedSetup(lines, i, match[1]) : readTopLevelBracketBlock(lines, i, match[1]);
        output.push(...lines.slice(i, block.endIndex + 1).map((l) => l.originalText));
        i = block.endIndex;
        continue;
      }
      if (/^\s*\\(?:include|input)\s*\{/u.test(raw)) {
        output.push(lines[i].originalText);
        continue;
      }
      break;
    }
    return output.join("\n");
  }
  function readNamedSetup(lines, index, command) {
    const first = getLineText(lines[index]);
    const prefix = "\\" + command + "[";
    const rest = first.trimStart().slice(prefix.length);
    const named = rest.match(/^([\p{L}_][\p{L}\p{N}_-]*)\]\s*\[/u);
    const input = [...lines];
    if (named) input[index] = { text: prefix + rest.slice(named[0].length) };
    return { ...readTopLevelBracketBlock(input, index, command), name: named?.[1] ?? null };
  }
  function validateHeadingTemplate(source, lineNumber) {
    const plain = splitSourceLines(source).map((line) => stripCommentFromLine(line).text).join("\n");
    if (/\\(?:setup|juan|section|subsection|input|include|useprofile|image|newpage|begin|end)\b/u.test(maskEscapes(plain))) throw createSyntaxError("Heading templates may contain scoped formatting only.", lineNumber);
    const parsed = parseTextCommandFragment(mapMetadataReferences(plain, () => "\u6587", lineNumber));
    if (parsed.contentKind !== "renderable") throw createSyntaxError("Heading template requires renderable content.", lineNumber);
    return parsed;
  }
  function parseHeadingSetup(source, lineNumber, kind) {
    const result = {};
    for (const entry of splitTopLevelStatements(source)) {
      const option = entry.match(/^(heading|break|resetleaf|repeatopening)\s*:\s*(.*)$/su);
      if (!option || Object.hasOwn(result, option[1])) throw createSyntaxError("Unknown or duplicate heading setup option.", lineNumber);
      const [, key, value] = option;
      if (key === "heading") {
        result.heading = parseRequiredBracedValue(value, lineNumber, "heading");
        validateHeadingTemplate(result.heading, lineNumber);
      } else if (key === "break") {
        if (!/^\.(column|page|folio)$/u.test(value)) throw createSyntaxError("Heading break requires .column, .page, or .folio.", lineNumber);
        result.break = value.slice(1);
      } else if (key === "resetleaf") {
        if (!/^(true|false)$/u.test(value)) throw createSyntaxError("resetleaf requires a boolean.", lineNumber);
        result.resetleaf = value === "true";
      } else {
        if (kind !== "section" || !/^\.(none|juan)$/u.test(value)) throw createSyntaxError("Only sections support repeatopening:.none or .juan.", lineNumber);
        result.repeatopening = value.slice(1);
      }
    }
    if (!Object.keys(result).length) throw createSyntaxError("Heading setup requires settings.", lineNumber);
    return result;
  }

  // engine/scene/decorations/fishtail_geometry.js
  var import_clipper_lib = __toESM(require_clipper(), 1);
  var CANONICAL_WIDTH = 6;
  var BOTTOM_Y = 3;
  var SHAPE_DEFAULTS = Object.freeze({
    plain: Object.freeze({ high: 0.5, low: 1 / 6 }),
    concave: Object.freeze({ high: 0.5, low: 1 / 6 }),
    convex: Object.freeze({ high: 0.5, low: 1 / 6 }),
    crown: Object.freeze({ high: 2.9 / 6, low: 1 / 6, mid: 2.06 / 6 }),
    vase: Object.freeze({ high: 4.1 / 6, low: 0.85 / 6, mid: 2.35 / 6 }),
    flower: Object.freeze({ high: 2.5605 / 6, low: 0.558 / 6, mid: 1.4225 / 6 }),
    "flower-concave": Object.freeze({ high: 2.88 / 6, low: 0.7 / 6, mid: 1.66 / 6 })
  });
  var SHAPE_NAMES = Object.freeze(Object.keys(SHAPE_DEFAULTS));
  var SHAPES_WITH_MID = /* @__PURE__ */ new Set(["crown", "vase", "flower", "flower-concave"]);
  var DEFAULT_TOPCIRCLE_RADIUS = 0.55 / 6;
  var DEFAULT_TOPCIRCLE_HEIGHT = 0.6 / 6;
  function circlePath(cx, cy, r) {
    const x0 = (cx - r).toFixed(4);
    const x1 = (cx + r).toFixed(4);
    const y = cy.toFixed(4);
    const rs = Number(r.toFixed(4));
    return `M${x0} ${y} A${rs} ${rs} 0 1 0 ${x1} ${y} A${rs} ${rs} 0 1 0 ${x0} ${y} Z`;
  }
  var FLOWER_PETAL_PATHS = Object.freeze([
    "M0.964450 2.035550 C0.985664 2.438600 0.678072 2.682552 0.402301 2.597699 C0.317448 2.321928 0.561400 2.014336 0.964450 2.035550 Z",
    "M1.123550 2.035550 C1.526600 2.014336 1.770552 2.321928 1.685699 2.597699 C1.409928 2.682552 1.102336 2.438600 1.123550 2.035550 Z",
    "M0.964450 1.876450 C0.561400 1.897664 0.317448 1.590072 0.402301 1.314301 C0.678072 1.229448 0.985664 1.473400 0.964450 1.876450 Z",
    "M5.035550 2.035550 C5.014336 2.438600 5.321928 2.682552 5.597699 2.597699 C5.682552 2.321928 5.438600 2.014336 5.035550 2.035550 Z",
    "M4.876450 2.035550 C4.473400 2.014336 4.229448 2.321928 4.314301 2.597699 C4.590072 2.682552 4.897664 2.438600 4.876450 2.035550 Z",
    "M5.035550 1.876450 C5.438600 1.897664 5.682552 1.590072 5.597699 1.314301 C5.321928 1.229448 5.014336 1.473400 5.035550 1.876450 Z"
  ]);
  var THREE_CIRCLE_CENTERS = Object.freeze([
    [0.6834, 2.3166],
    [1.5128, 2.3166],
    [0.6834, 1.4872],
    [5.3166, 2.3166],
    [4.4872, 2.3166],
    [5.3166, 1.4872]
  ]);
  var SINGLE_CIRCLE_CENTERS = Object.freeze([
    [0.9599, 2.0401],
    [5.0401, 2.0401]
  ]);
  function buildCornerArcPaths(sw) {
    const inset = Math.min(0.45, sw * 0.5);
    const R = 1.65;
    const dx = Math.sqrt(Math.max(0, R * R - inset * inset));
    const yTop = (BOTTOM_Y - dx).toFixed(4);
    const xBot = dx.toFixed(4);
    const xTopL = inset.toFixed(4);
    const xTopR = (CANONICAL_WIDTH - inset).toFixed(4);
    const yBot = (BOTTOM_Y - inset).toFixed(4);
    const xBotR = (CANONICAL_WIDTH - dx).toFixed(4);
    return [
      `M${xTopL} ${yTop} A${R} ${R} 0 0 1 ${xBot} ${yBot}`,
      `M${xTopR} ${yTop} A${R} ${R} 0 0 0 ${xBotR} ${yBot}`
    ];
  }
  var CUTOUT_REGISTRY = Object.freeze({
    none: Object.freeze({
      allowedShapes: SHAPE_NAMES,
      hollowOnly: false,
      getPaths: () => []
    }),
    petal: Object.freeze({
      allowedShapes: Object.freeze(["flower", "flower-concave", "plain", "concave", "convex"]),
      hollowOnly: false,
      getPaths: () => FLOWER_PETAL_PATHS
    }),
    circles: Object.freeze({
      allowedShapes: Object.freeze(["flower", "flower-concave", "plain", "concave", "convex"]),
      hollowOnly: false,
      getPaths: () => THREE_CIRCLE_CENTERS.map(([cx, cy]) => circlePath(cx, cy, 0.16))
    }),
    circle: Object.freeze({
      allowedShapes: SHAPE_NAMES,
      hollowOnly: false,
      getPaths: () => SINGLE_CIRCLE_CENTERS.map(([cx, cy]) => circlePath(cx, cy, 0.16))
    }),
    "corner-arc": Object.freeze({
      allowedShapes: Object.freeze(["flower", "flower-concave", "plain", "concave", "convex"]),
      hollowOnly: true,
      getPaths: (sw) => {
        const arcs = buildCornerArcPaths(sw);
        return [
          circlePath(0.72, 2.28, 0.22),
          arcs[0],
          circlePath(5.28, 2.28, 0.22),
          arcs[1]
        ];
      }
    }),
    arc: Object.freeze({
      allowedShapes: Object.freeze(["flower", "flower-concave", "plain", "concave", "convex"]),
      hollowOnly: true,
      getPaths: (sw) => buildCornerArcPaths(sw)
    })
  });
  var CUTOUT_NAMES = Object.freeze(Object.keys(CUTOUT_REGISTRY));
  var BUILT_IN_FISHTAILS = Object.freeze({
    black: Object.freeze({
      shape: "plain",
      fill: "solid",
      cutout: "none",
      topLine: false,
      bottomLine: true,
      topGap: 1,
      bottomGap: 1,
      topCircle: null
    }),
    white: Object.freeze({
      shape: "plain",
      fill: "none",
      cutout: "none",
      topLine: false,
      bottomLine: true,
      topGap: 1,
      bottomGap: 1,
      topCircle: null
    }),
    flower: Object.freeze({
      shape: "flower",
      fill: "solid",
      cutout: "petal",
      topLine: true,
      bottomLine: true,
      topGap: 1,
      bottomGap: 1,
      topCircle: null
    }),
    "flower-solid": Object.freeze({
      shape: "flower",
      fill: "solid",
      cutout: "none",
      topLine: true,
      bottomLine: true,
      topGap: 1,
      bottomGap: 1,
      topCircle: null
    }),
    "flower-white": Object.freeze({
      shape: "flower",
      fill: "none",
      cutout: "petal",
      topLine: true,
      bottomLine: true,
      topGap: 1,
      bottomGap: 1,
      topCircle: null
    })
  });
  var BUILT_IN_FISHTAIL_NAMES = Object.freeze(Object.keys(BUILT_IN_FISHTAILS));
  var LEGACY_FISHTAIL_NAMES = /* @__PURE__ */ new Set(["black", "flower", "flower-solid"]);
  function sampleFlowerPieces() {
    const radius2 = 1.4225;
    const apex2 = 2.442;
    const arc = [];
    for (let i = 0; i <= 80; i++) {
      const angle = -Math.PI / 2 + Math.PI / 2 * (i / 80);
      arc.push([radius2 * Math.cos(angle), 1.5775 + radius2 * 0.8 * Math.sin(angle)]);
    }
    const controls2 = [[radius2, 1.5775], [radius2 + 0.62, 1.4575], [2.82, apex2 - 0.4], [3, apex2]];
    const bez = [];
    for (let i = 0; i <= 80; i++) {
      const t2 = i / 80;
      const u = 1 - t2;
      bez.push([
        u ** 3 * controls2[0][0] + 3 * u * u * t2 * controls2[1][0] + 3 * u * t2 * t2 * controls2[2][0] + t2 ** 3 * controls2[3][0],
        u ** 3 * controls2[0][1] + 3 * u * u * t2 * controls2[1][1] + 3 * u * t2 * t2 * controls2[2][1] + t2 ** 3 * controls2[3][1]
      ]);
    }
    const arcConcave = [];
    const y0c = 0.12;
    const shoulderY = 1.34;
    const apexConcave = 2.3;
    const c1 = [0.48, 0.9];
    for (let i = 0; i <= 80; i++) {
      const t2 = i / 80;
      const u = 1 - t2;
      arcConcave.push([
        2 * u * t2 * c1[0] + t2 * t2 * radius2,
        u * u * y0c + 2 * u * t2 * c1[1] + t2 * t2 * shoulderY
      ]);
    }
    const bezConcave = [];
    const cc = [1.96, 2.02];
    for (let i = 0; i <= 80; i++) {
      const t2 = i / 80;
      const u = 1 - t2;
      bezConcave.push([
        u * u * radius2 + 2 * u * t2 * cc[0] + t2 * t2 * 3,
        u * u * shoulderY + 2 * u * t2 * cc[1] + t2 * t2 * apexConcave
      ]);
    }
    return {
      arc,
      bez,
      shoulder: [radius2, 1.5775],
      arcConcave,
      bezConcave,
      shoulderConcave: [radius2, shoulderY]
    };
  }
  var FLOWER_PIECES = sampleFlowerPieces();
  function mirrorLeftHalf(leftPts) {
    const hasCenter = leftPts.length > 0 && Math.abs(leftPts[leftPts.length - 1][0] - 3) < 1e-4;
    const right = (hasCenter ? leftPts.slice(0, -1) : leftPts).slice().reverse().map(([x, y]) => [CANONICAL_WIDTH - x, y]);
    return [...leftPts, ...right];
  }
  function sampleQuadLeftHalf(yStart, cx, cy, yEnd, steps = 80) {
    const pts = [];
    for (let i = 0; i <= steps; i++) {
      const t2 = i / steps;
      const u = 1 - t2;
      pts.push([
        2 * u * t2 * cx + t2 * t2 * 3,
        u * u * yStart + 2 * u * t2 * cy + t2 * t2 * yEnd
      ]);
    }
    return pts;
  }
  function sampleVaseLeftHalf(yTop, yApex, uWaist = 0.54) {
    const dy = yApex - yTop;
    const toPt = (x, u) => [x, yTop + u * dy];
    const uw = Math.max(0.2, Math.min(0.75, uWaist));
    const uBulb = uw + (1 - uw) * 0.56;
    const seg1 = [toPt(0, 0), toPt(1.35, uw * 0.26), toPt(2.55, uw * 0.67), toPt(2.55, uw)];
    const seg2 = [toPt(2.55, uw), toPt(2.55, uw + (uBulb - uw) * 0.38), toPt(2.05, uw + (uBulb - uw) * 0.62), toPt(2.05, uBulb)];
    const seg3 = [toPt(2.05, uBulb), toPt(2.05, uBulb + (1 - uBulb) * 0.5), toPt(2.66, uBulb + (1 - uBulb) * 0.55), toPt(3, 1)];
    const sampleCubic = (c, steps, start) => {
      const out = [];
      for (let i = start; i <= steps; i++) {
        const t2 = i / steps;
        const u = 1 - t2;
        out.push([
          u ** 3 * c[0][0] + 3 * u * u * t2 * c[1][0] + 3 * u * t2 * t2 * c[2][0] + t2 ** 3 * c[3][0],
          u ** 3 * c[0][1] + 3 * u * u * t2 * c[1][1] + 3 * u * t2 * t2 * c[2][1] + t2 ** 3 * c[3][1]
        ]);
      }
      return out;
    };
    return [...sampleCubic(seg1, 45, 0), ...sampleCubic(seg2, 35, 1), ...sampleCubic(seg3, 35, 1)];
  }
  function remapVertical(pts, oldMinY, oldMaxY, newMinY, newMaxY) {
    const span = oldMaxY - oldMinY || 1;
    const newSpan = newMaxY - newMinY;
    return pts.map(([x, y]) => [x, newMinY + (y - oldMinY) / span * newSpan]);
  }
  var PRECISION = 1e6;
  var toIntPath = (pts) => pts.map(([x, y]) => ({ X: Math.round(x * PRECISION), Y: Math.round(y * PRECISION) }));
  function clipPaths(subject, clips, operation) {
    const engine = new import_clipper_lib.default.Clipper();
    engine.AddPaths(subject, import_clipper_lib.default.PolyType.ptSubject, true);
    if (clips?.length) {
      engine.AddPaths(clips, import_clipper_lib.default.PolyType.ptClip, true);
    }
    const result = [];
    engine.Execute(operation, result, import_clipper_lib.default.PolyFillType.pftNonZero, import_clipper_lib.default.PolyFillType.pftNonZero);
    return result;
  }
  function bufferOpenPolyline(pts, distance, joinType = import_clipper_lib.default.JoinType.jtRound) {
    const extended = [[-1.5, pts[0][1]], ...pts, [CANONICAL_WIDTH + 1.5, pts[pts.length - 1][1]]];
    const offset = new import_clipper_lib.default.ClipperOffset(3, PRECISION * 1e-4);
    offset.AddPath(toIntPath(extended), joinType, import_clipper_lib.default.EndType.etOpenButt);
    const result = [];
    offset.Execute(result, distance * PRECISION);
    return result;
  }
  function insetClosedPolygons(intPolygons, distance) {
    const offset = new import_clipper_lib.default.ClipperOffset(3, PRECISION * 1e-4);
    offset.AddPaths(intPolygons, import_clipper_lib.default.JoinType.jtMiter, import_clipper_lib.default.EndType.etClosedPolygon);
    const result = [];
    offset.Execute(result, -distance * PRECISION);
    return result;
  }
  function polygonsToSvgPath(polygons) {
    return polygons.map((points) => `M${points.map(({ X, Y }) => `${(X / PRECISION).toFixed(4)} ${(Y / PRECISION).toFixed(4)}`).join(" L")} Z`).join(" ");
  }
  function minYOfPolygons(polygons) {
    let minY = Infinity;
    for (const poly of polygons) {
      for (const { Y } of poly) {
        const y = Y / PRECISION;
        if (y < minY) minY = y;
      }
    }
    return minY;
  }
  function minYAtCenterX(polygons, centerX = 3) {
    let minY = Infinity;
    for (const poly of polygons) {
      for (let i = 0; i < poly.length; i++) {
        const a = poly[i];
        const b = poly[(i + 1) % poly.length];
        const ax = a.X / PRECISION;
        const ay = a.Y / PRECISION;
        const bx = b.X / PRECISION;
        const by = b.Y / PRECISION;
        if (ax <= centerX && bx >= centerX || bx <= centerX && ax >= centerX) {
          const dx = bx - ax;
          const y = Math.abs(dx) < 1e-9 ? Math.min(ay, by) : ay + (centerX - ax) / dx * (by - ay);
          if (y < minY) minY = y;
        }
      }
    }
    return minY;
  }
  function resolveDimInCanonical(val, defaultRatio, banxinWidth, dividerStrokeWidth) {
    const scale = banxinWidth / CANONICAL_WIDTH;
    if (val == null) return defaultRatio * CANONICAL_WIDTH;
    if (typeof val === "number") return val * CANONICAL_WIDTH;
    if (typeof val === "object") {
      if (val.kind === "length") return val.px / scale;
      if (val.kind === "ref") {
        const basePx = val.target === "geometry.dividerstroke" ? dividerStrokeWidth : banxinWidth;
        return basePx * val.factor / scale;
      }
    }
    return defaultRatio * CANONICAL_WIDTH;
  }
  function resolveGapInCanonical(val, defaultMultiple, banxinWidth, dividerStrokeWidth) {
    const scale = banxinWidth / CANONICAL_WIDTH;
    const sw = dividerStrokeWidth / scale;
    if (val == null) return defaultMultiple * sw;
    if (typeof val === "number") return val * sw;
    if (typeof val === "object") {
      if (val.kind === "length") return val.px / scale;
      if (val.kind === "ref") {
        const basePx = val.target === "banxin.width" ? banxinWidth : dividerStrokeWidth;
        return basePx * val.factor / scale;
      }
    }
    return defaultMultiple * sw;
  }
  function resolveFishtailSpec(specOrName, fishtailStyles = null) {
    if (!specOrName || specOrName === "none") return null;
    if (typeof specOrName === "string") {
      const custom = fishtailStyles?.[specOrName];
      if (custom) return resolveFishtailSpec(custom, fishtailStyles);
      const builtin = BUILT_IN_FISHTAILS[specOrName];
      if (builtin) return { ...builtin };
      return { ...BUILT_IN_FISHTAILS.black };
    }
    const base = specOrName.base ? resolveFishtailSpec(specOrName.base, fishtailStyles) : null;
    const shape = specOrName.shape ?? base?.shape ?? "plain";
    const fill = specOrName.fill ?? base?.fill ?? "solid";
    const cutout = specOrName.cutout ?? base?.cutout ?? (shape === "flower" ? "petal" : "none");
    const topLine = specOrName.topLine ?? base?.topLine ?? (shape === "flower" || shape === "flower-concave");
    const bottomLine = specOrName.bottomLine ?? base?.bottomLine ?? true;
    const topGap = specOrName.topGap ?? specOrName.gap ?? base?.topGap ?? 1;
    const bottomGap = specOrName.bottomGap ?? specOrName.gap ?? base?.bottomGap ?? 1;
    const high = specOrName.high ?? base?.high ?? null;
    const low = specOrName.low ?? base?.low ?? null;
    const mid = specOrName.mid ?? base?.mid ?? null;
    let topCircle = base?.topCircle ? { ...base.topCircle } : null;
    if (specOrName.topCircle === false) {
      topCircle = null;
    } else if (specOrName.topCircle === true) {
      topCircle = topCircle ?? { radius: null, height: null };
    } else if (specOrName.topCircle && typeof specOrName.topCircle === "object") {
      topCircle = {
        radius: specOrName.topCircle.radius ?? topCircle?.radius ?? null,
        height: specOrName.topCircle.height ?? topCircle?.height ?? null
      };
    }
    return { shape, fill, cutout, topLine, bottomLine, topGap, bottomGap, high, low, mid, topCircle };
  }
  var geometryCache = /* @__PURE__ */ new Map();
  function computeParametricFishtail(spec, banxinWidth, dividerStrokeWidth) {
    const scale = banxinWidth / CANONICAL_WIDTH;
    const sw = dividerStrokeWidth / scale;
    const defaults = SHAPE_DEFAULTS[spec.shape] ?? SHAPE_DEFAULTS.plain;
    const filled = spec.fill !== "none";
    const effTopH = Math.max(0.3, resolveDimInCanonical(spec.high, defaults.high, banxinWidth, dividerStrokeWidth));
    const rawLowH = Math.max(
      0,
      Math.min(effTopH - 0.15, resolveDimInCanonical(spec.low, defaults.low, banxinWidth, dividerStrokeWidth))
    );
    const isTouchingBottom = rawLowH < 1e-4;
    const effLowH = !filled && rawLowH < sw ? sw : rawLowH;
    const yTop = BOTTOM_Y - effTopH;
    const yApex = BOTTOM_Y - effLowH;
    const topGap = Math.max(0, resolveGapInCanonical(spec.topGap, 1, banxinWidth, dividerStrokeWidth));
    const bottomGap = Math.max(0, resolveGapInCanonical(spec.bottomGap, 1, banxinWidth, dividerStrokeWidth));
    const bottomLineY = BOTTOM_Y + bottomGap + sw * 0.5;
    const effMidRaw = spec.mid != null ? resolveDimInCanonical(spec.mid, defaults.mid ?? (defaults.high + defaults.low) / 2, banxinWidth, dividerStrokeWidth) : null;
    const tcRadius = spec.topCircle ? resolveDimInCanonical(spec.topCircle.radius, DEFAULT_TOPCIRCLE_RADIUS, banxinWidth, dividerStrokeWidth) : 0;
    const tcHeight = spec.topCircle ? resolveDimInCanonical(spec.topCircle.height, DEFAULT_TOPCIRCLE_HEIGHT, banxinWidth, dividerStrokeWidth) : 0;
    const cacheKey = [
      spec.shape,
      filled ? "1" : "0",
      spec.cutout,
      spec.topLine ? "1" : "0",
      spec.bottomLine ? "1" : "0",
      sw.toFixed(5),
      effTopH.toFixed(4),
      rawLowH.toFixed(4),
      effMidRaw != null ? effMidRaw.toFixed(4) : "-",
      topGap.toFixed(4),
      bottomGap.toFixed(4),
      spec.topCircle ? `${tcRadius.toFixed(4)}:${tcHeight.toFixed(4)}` : "-"
    ].join("|");
    const cached = geometryCache.get(cacheKey);
    if (cached) return cached;
    let topEdge;
    let bodyPolygonsPts;
    let topCenterAnchorY = yApex;
    let contourJoin = import_clipper_lib.default.JoinType.jtRound;
    if (spec.shape === "plain") {
      topEdge = [[0, yTop], [3, yApex], [6, yTop]];
      contourJoin = import_clipper_lib.default.JoinType.jtMiter;
      bodyPolygonsPts = filled && isTouchingBottom ? [[[0, yTop], [3, BOTTOM_Y], [0, BOTTOM_Y]], [[6, yTop], [6, BOTTOM_Y], [3, BOTTOM_Y]]] : [[...topEdge, [6, BOTTOM_Y], [0, BOTTOM_Y]]];
    } else if (spec.shape === "crown") {
      const defaultMidH = effLowH + (effTopH - effLowH) * 0.56;
      const effMidH = Math.max(effLowH + 0.12, Math.min(effTopH, effMidRaw ?? defaultMidH));
      const yTooth = BOTTOM_Y - effMidH;
      const leftPts = [[0, yTop], [1.9, yApex], [3, yTooth]];
      topEdge = mirrorLeftHalf(leftPts);
      contourJoin = import_clipper_lib.default.JoinType.jtMiter;
      topCenterAnchorY = yTooth;
      bodyPolygonsPts = filled && isTouchingBottom ? [
        [[0, yTop], [1.9, BOTTOM_Y], [0, BOTTOM_Y]],
        [[1.9, BOTTOM_Y], [3, yTooth], [4.1, BOTTOM_Y]],
        [[4.1, BOTTOM_Y], [6, yTop], [6, BOTTOM_Y]]
      ] : [[...topEdge, [6, BOTTOM_Y], [0, BOTTOM_Y]]];
    } else if (spec.shape === "vase") {
      const defaultMidH = effLowH + (effTopH - effLowH) * 0.46;
      const effMidH = Math.max(effLowH + 0.2, Math.min(effTopH - 0.2, effMidRaw ?? defaultMidH));
      const uWaist = (effTopH - effMidH) / (effTopH - effLowH || 1);
      const leftHalf = sampleVaseLeftHalf(yTop, yApex, uWaist);
      topEdge = mirrorLeftHalf(leftHalf);
      bodyPolygonsPts = filled && isTouchingBottom ? [
        [...leftHalf, [0, BOTTOM_Y]],
        [...leftHalf.slice().reverse().map(([x, y]) => [CANONICAL_WIDTH - x, y]), [6, BOTTOM_Y]]
      ] : [[...topEdge, [6, BOTTOM_Y], [0, BOTTOM_Y]]];
    } else if (spec.shape === "concave" || spec.shape === "convex") {
      const dy = yApex - yTop;
      const len = Math.hypot(3, dy);
      const dir = spec.shape === "concave" ? 1 : -1;
      const bend = 0.38 * (dy / 2);
      const cx = 1.5 - dir * bend * (dy / len);
      const cy = (yTop + yApex) / 2 + dir * bend * (3 / len);
      const leftHalf = sampleQuadLeftHalf(yTop, cx, cy, yApex);
      topEdge = mirrorLeftHalf(leftHalf);
      bodyPolygonsPts = filled && isTouchingBottom ? [
        [...leftHalf, [0, BOTTOM_Y]],
        [...leftHalf.slice().reverse().map(([x, y]) => [CANONICAL_WIDTH - x, y]), [6, BOTTOM_Y]]
      ] : [[...topEdge, [6, BOTTOM_Y], [0, BOTTOM_Y]]];
    } else {
      const isConcave = spec.shape === "flower-concave";
      const nativeArc = isConcave ? FLOWER_PIECES.arcConcave : FLOWER_PIECES.arc;
      const nativeBez = isConcave ? FLOWER_PIECES.bezConcave : FLOWER_PIECES.bez;
      const nativeShoulder = isConcave ? FLOWER_PIECES.shoulderConcave : FLOWER_PIECES.shoulder;
      const nativeTopY = nativeArc[0][1];
      const nativeShoulderY = nativeShoulder[1];
      const nativeApexY = nativeBez[nativeBez.length - 1][1];
      const nativeMidRatio = (nativeApexY - nativeShoulderY) / (nativeApexY - nativeTopY);
      const defaultMidH = effLowH + nativeMidRatio * (effTopH - effLowH);
      const effMidH = Math.max(effLowH + 0.12, Math.min(effTopH - 0.12, effMidRaw ?? defaultMidH));
      const yShoulder = BOTTOM_Y - effMidH;
      const arcPiece = remapVertical(nativeArc, nativeTopY, nativeShoulderY, yTop, yShoulder);
      const bezPiece = remapVertical(nativeBez, nativeShoulderY, nativeApexY, yShoulder, yApex);
      const leftHalf = [...arcPiece, ...bezPiece.slice(1)];
      topEdge = mirrorLeftHalf(leftHalf);
      bodyPolygonsPts = filled && isTouchingBottom ? [
        [...leftHalf, [0, BOTTOM_Y]],
        [...leftHalf.slice().reverse().map(([x, y]) => [CANONICAL_WIDTH - x, y]), [6, BOTTOM_Y]]
      ] : [[...topEdge, [6, BOTTOM_Y], [0, BOTTOM_Y]]];
    }
    const intBodyPolys = bodyPolygonsPts.map(toIntPath);
    const { ctDifference, ctIntersection } = import_clipper_lib.default.ClipType;
    let bandPath = "";
    let topMinY = yTop;
    if (spec.topLine) {
      const innerSep = topGap > 1e-6 ? bufferOpenPolyline(topEdge, topGap, contourJoin) : [];
      const outerBuf = bufferOpenPolyline(topEdge, topGap + sw, contourJoin);
      const maxOffsetY = yTop - (topGap + sw) * 4 - 2;
      const hClip = [toIntPath([[0, maxOffsetY], [CANONICAL_WIDTH, maxOffsetY], [CANONICAL_WIDTH, BOTTOM_Y], [0, BOTTOM_Y]])];
      const bandPolys = clipPaths(
        clipPaths(outerBuf, [...innerSep, ...intBodyPolys], ctDifference),
        hClip,
        ctIntersection
      );
      bandPath = polygonsToSvgPath(bandPolys);
      const bandMinY = minYOfPolygons(bandPolys);
      if (Number.isFinite(bandMinY)) topMinY = Math.min(topMinY, bandMinY);
      const centerBandY = minYAtCenterX(bandPolys, 3);
      if (Number.isFinite(centerBandY)) topCenterAnchorY = centerBandY;
    }
    const cutoutDef = CUTOUT_REGISTRY[spec.cutout] ?? CUTOUT_REGISTRY.none;
    const cutoutPaths = filled && cutoutDef.hollowOnly ? [] : cutoutDef.getPaths(sw);
    const layers = [];
    if (filled) {
      const bodyPath = polygonsToSvgPath(intBodyPolys);
      const combinedD = cutoutPaths.length ? `${bodyPath} ${cutoutPaths.join(" ")}` : bodyPath;
      layers.push(`<path fill="currentColor" fill-rule="evenodd" data-divider-contour="true" d="${combinedD}"/>`);
    } else {
      const ext = Math.max(2, sw * 4);
      const p0 = topEdge[0];
      const p1 = topEdge[1] ?? [3, BOTTOM_Y];
      const pLast = topEdge[topEdge.length - 1];
      const pPrev = topEdge[topEdge.length - 2] ?? [3, BOTTOM_Y];
      const leftDx = p1[0] - p0[0];
      const leftSlope = Math.abs(leftDx) > 1e-4 ? Math.max(-4, Math.min(4, (p1[1] - p0[1]) / leftDx)) : 0;
      const rightDx = pLast[0] - pPrev[0];
      const rightSlope = Math.abs(rightDx) > 1e-4 ? Math.max(-4, Math.min(4, (pLast[1] - pPrev[1]) / rightDx)) : 0;
      const extTopEdge = [
        [-ext, Math.min(BOTTOM_Y - 0.05, p0[1] - leftSlope * ext)],
        ...topEdge,
        [CANONICAL_WIDTH + ext, Math.min(BOTTOM_Y - 0.05, pLast[1] + rightSlope * ext)]
      ];
      const extBodyPolys = [toIntPath([...extTopEdge, [CANONICAL_WIDTH + ext, BOTTOM_Y], [-ext, BOTTOM_Y]])];
      const insetPolys = insetClosedPolygons(extBodyPolys, sw);
      const ringPolys = insetPolys.length ? clipPaths(intBodyPolys, insetPolys, ctDifference) : intBodyPolys;
      const ringPath = polygonsToSvgPath(ringPolys);
      layers.push(`<path fill="currentColor" fill-rule="evenodd" data-divider-contour="true" d="${ringPath}"/>`);
      if (cutoutPaths.length) {
        const cutoutSw = cutoutDef.hollowOnly ? sw * 0.9 : sw * 0.85;
        layers.push(`<path fill="none" stroke="currentColor" stroke-width="${cutoutSw.toFixed(4)}" stroke-linejoin="round" d="${cutoutPaths.join(" ")}"/>`);
      }
    }
    if (bandPath) {
      layers.push(`<path fill="currentColor" fill-rule="nonzero" data-divider-band="true" d="${bandPath}"/>`);
    }
    let topCircleMinY = topMinY;
    if (spec.topCircle) {
      const cy = topCenterAnchorY - tcHeight - tcRadius - sw * 0.5;
      topCircleMinY = cy - tcRadius - sw * 0.5;
      layers.push(`<circle cx="3" cy="${cy.toFixed(4)}" r="${tcRadius.toFixed(4)}" fill="none" stroke="currentColor"/>`);
    }
    if (spec.bottomLine) {
      layers.push(`<path d="M0 ${bottomLineY.toFixed(4)} H6" fill="none" stroke="currentColor"/>`);
    }
    const viewMinY = Math.min(yTop, topMinY, topCircleMinY);
    const viewMaxY = spec.bottomLine ? bottomLineY + sw * 0.5 : BOTTOM_Y;
    const viewHeight = viewMaxY - viewMinY;
    const result = {
      markup: layers.join("\n"),
      viewMinY,
      viewMaxY,
      viewHeight,
      bottomLineY,
      strokeWidth: sw
    };
    geometryCache.set(cacheKey, result);
    if (geometryCache.size > 64) {
      geometryCache.delete(geometryCache.keys().next().value);
    }
    return result;
  }

  // engine/language/banxin_parser.js
  var BARE_NUM_RE = /^(?:\d+(?:\.\d+)?|\.\d+)$/u;
  var UNIT_LEN_RE = /^(\d+(?:\.\d+)?|\.\d+)\s*(pt|mm|cm|px)$/u;
  var FISHTAIL_REF_RE = /^(\d+(?:\.\d+)?|\.\d+)\s*\.\s*(banxin\.width|geometry\.dividerstroke)$/u;
  function parseFishtailRatioOrLength(rawValue, lineNumber, fieldName, { min = 0, max = null, positive = false } = {}) {
    const source = String(rawValue).trim();
    if (BARE_NUM_RE.test(source)) {
      const num = Number(source);
      if (!Number.isFinite(num)) throw createSyntaxError(`Invalid "${fieldName}" value "${rawValue}".`, lineNumber);
      if (positive && num <= 0) throw createSyntaxError(`"${fieldName}" must be positive.`, lineNumber);
      if (min != null && num < min) throw createSyntaxError(`"${fieldName}" must be at least ${min}.`, lineNumber);
      if (max != null && num > max) throw createSyntaxError(`"${fieldName}" must be at most ${max}.`, lineNumber);
      return num;
    }
    const refMatch = source.match(FISHTAIL_REF_RE);
    if (refMatch) {
      const factor = Number(refMatch[1]);
      if (!Number.isFinite(factor) || (positive ? factor <= 0 : factor < 0)) {
        throw createSyntaxError(`Invalid "${fieldName}" reference "${rawValue}".`, lineNumber);
      }
      return { kind: "ref", target: refMatch[2], factor };
    }
    if (UNIT_LEN_RE.test(source)) {
      const pt = parseLengthValue(source, lineNumber, fieldName, { min: min != null && min > 0 ? 0 : null, positive });
      return { kind: "length", pt, px: pt * PT_TO_CSS_PX };
    }
    throw createSyntaxError(
      `"${fieldName}" must be a ratio, length (e.g. 12pt, 4mm), or .banxin.width / .geometry.dividerstroke reference.`,
      lineNumber
    );
  }
  function parseBoolOption(rawValue, lineNumber, fieldName) {
    const source = String(rawValue).trim();
    if (source === "true") return true;
    if (source === "false") return false;
    throw createSyntaxError(`"${fieldName}" must be true or false.`, lineNumber);
  }
  var FISHTAIL_TOPCIRCLE_SCHEMA = {
    radius: {
      parse: (v, ln) => parseFishtailRatioOrLength(v, ln, "topcircle radius", { positive: true, max: 1 })
    },
    height: {
      parse: (v, ln) => parseFishtailRatioOrLength(v, ln, "topcircle height", { min: 0, max: 2 })
    }
  };
  function parseFishtailTopCircleDirectives(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, FISHTAIL_TOPCIRCLE_SCHEMA, lineNumber, "topcircle", {
      allowEmpty: true,
      initial: () => ({ radius: null, height: null })
    });
  }
  var FISHTAIL_SCHEMA = {
    base: {
      parse(value, ln) {
        const m = value.trim().match(/^\.([\p{L}_][\p{L}\p{N}_-]*)$/u);
        if (!m || m[1] === "none") throw createSyntaxError('"base" must be a fishtail name like .flower.', ln);
        return m[1];
      }
    },
    shape: enumField(SHAPE_NAMES),
    high: {
      parse: (v, ln) => parseFishtailRatioOrLength(v, ln, "high", { positive: true, max: 3 })
    },
    low: {
      parse: (v, ln) => parseFishtailRatioOrLength(v, ln, "low", { min: 0, max: 3 })
    },
    mid: {
      parse: (v, ln) => parseFishtailRatioOrLength(v, ln, "mid", { min: 0, max: 3 })
    },
    fill: enumField(["solid", "none"]),
    cutout: enumField(CUTOUT_NAMES),
    topline: {
      apply(v, out, ln) {
        out.topLine = parseBoolOption(v, ln, "topline");
      }
    },
    bottomline: {
      apply(v, out, ln) {
        out.bottomLine = parseBoolOption(v, ln, "bottomline");
      }
    },
    gap: {
      parse: (v, ln) => parseFishtailRatioOrLength(v, ln, "gap", { min: 0, max: 10 })
    },
    topgap: {
      apply(v, out, ln) {
        out.topGap = parseFishtailRatioOrLength(v, ln, "topgap", { min: 0, max: 10 });
      }
    },
    bottomgap: {
      apply(v, out, ln) {
        out.bottomGap = parseFishtailRatioOrLength(v, ln, "bottomgap", { min: 0, max: 10 });
      }
    },
    topcircle: {
      apply(v, out, ln) {
        out.topCircle = parseBoolOption(v, ln, "topcircle");
      }
    }
  };
  function validateFishtailSpec(spec, lineNumber = 0, fishtailStyles = null) {
    const err = (msg) => lineNumber ? createSyntaxError(msg, lineNumber) : new Error(msg);
    let resolvedShape = spec.shape;
    let resolvedFill = spec.fill;
    let resolvedCutout = spec.cutout;
    let resolvedHigh = spec.high;
    let resolvedLow = spec.low;
    if (spec.base) {
      const baseDef = fishtailStyles?.[spec.base] ?? BUILT_IN_FISHTAILS[spec.base];
      if (fishtailStyles !== null && !baseDef) {
        throw err(`Unknown base fishtail ".${spec.base}".`);
      }
      if (baseDef) {
        resolvedShape = resolvedShape ?? baseDef.shape;
        resolvedFill = resolvedFill ?? baseDef.fill;
        resolvedCutout = resolvedCutout ?? baseDef.cutout;
        resolvedHigh = resolvedHigh ?? baseDef.high;
        resolvedLow = resolvedLow ?? baseDef.low;
      }
    }
    const shape = resolvedShape ?? "plain";
    const fill = resolvedFill ?? "solid";
    const defaults = SHAPE_DEFAULTS[shape] ?? SHAPE_DEFAULTS.plain;
    const highNum = typeof resolvedHigh === "number" ? resolvedHigh : resolvedHigh == null ? defaults.high : null;
    const lowNum = typeof resolvedLow === "number" ? resolvedLow : resolvedLow == null ? defaults.low : null;
    if (highNum != null && lowNum != null && highNum - lowNum < 0.05 - 1e-9) {
      throw err(`Fishtail "high" (${highNum}) must be at least 0.05 greater than "low" (${lowNum}).`);
    }
    if (spec.mid != null && (spec.shape || !spec.base || fishtailStyles !== null) && !SHAPES_WITH_MID.has(shape)) {
      throw err(`Fishtail "mid" is only supported for shapes: ${[...SHAPES_WITH_MID].join(", ")}.`);
    }
    if (resolvedCutout && resolvedCutout !== "none") {
      const cutoutDef = CUTOUT_REGISTRY[resolvedCutout];
      if (cutoutDef) {
        if ((spec.shape || !spec.base || fishtailStyles !== null) && !cutoutDef.allowedShapes.includes(shape)) {
          throw err(`Fishtail cutout ".${resolvedCutout}" is not supported on shape ".${shape}".`);
        }
        if (cutoutDef.hollowOnly && fill !== "none") {
          throw err(`Fishtail cutout ".${resolvedCutout}" is only allowed when fill is .none (hollow).`);
        }
      }
    }
  }
  function parseFishtailSpecDirectives(sourceText, lineNumber) {
    const indexedBlocks = [
      {
        pattern: /^topcircle\s*\[(.*)\]$/su,
        seenKey: () => "topcircle",
        label: () => "topcircle",
        apply(m, out, ln) {
          out.topCircle = parseFishtailTopCircleDirectives(m[1], ln);
        }
      }
    ];
    return parseDirectiveBlock(sourceText, FISHTAIL_SCHEMA, lineNumber, "fishtail", {
      indexedBlocks,
      initial: () => ({}),
      validate: (spec, ln) => validateFishtailSpec(spec, ln)
    });
  }
  function parseFishtailSetupDirectives(sourceText, lineNumber) {
    const styles = {};
    const statements = splitTopLevelStatements(sourceText);
    if (!statements.length) {
      throw createSyntaxError("\\setup[fishtail] requires at least one named fishtail definition.", lineNumber);
    }
    for (const entry of statements) {
      const match = entry.trim().match(/^([\p{L}_][\p{L}\p{N}_-]*)\s*\[(.*)\]$/su);
      if (!match) {
        throw createSyntaxError(`Invalid fishtail definition "${entry}". Use name[shape:...; ...];.`, lineNumber);
      }
      const [, name, body] = match;
      if (name === "none" || Object.hasOwn(BUILT_IN_FISHTAILS, name)) {
        throw createSyntaxError(`Cannot redefine built-in fishtail ".${name}".`, lineNumber);
      }
      if (Object.hasOwn(styles, name)) {
        throw createSyntaxError(`Duplicate fishtail definition "${name}".`, lineNumber);
      }
      styles[name] = parseFishtailSpecDirectives(body, lineNumber);
    }
    return styles;
  }
  function isFishtailSetupLine(rawLine) {
    return /^\s*\\fishtailsetup\[/u.test(rawLine);
  }
  function parseBanxinTail(value, lineNumber, nested = false) {
    const source = value.trim();
    if (!nested) {
      const m = source.match(/^\.([\p{L}_][\p{L}\p{N}_-]*)$/u);
      if (!m) {
        throw createSyntaxError(
          "Use tail:.flower (or .black, .white, .flower-solid, .flower-white, .none, or a named fishtail), or tail[...].",
          lineNumber
        );
      }
      const style = m[1];
      return style === "none" ? "none" : `top:${style},bottom:${style}`;
    }
    const entries = splitTopLevelStatements(source);
    if (!entries.length) return "none";
    const isSideMap = entries.every((entry) => /^(top|bottom)(?:\s*:|\s*\[)/u.test(entry.trim()));
    if (!isSideMap) {
      const spec = parseFishtailSpecDirectives(source, lineNumber);
      return { top: spec, bottom: structuredClone(spec) };
    }
    const seen = /* @__PURE__ */ new Set();
    const sideValues = { top: null, bottom: null };
    let hasInlineSpec = false;
    for (const entry of entries) {
      const trimmed = entry.trim();
      const blockMatch = trimmed.match(/^(top|bottom)\s*\[(.*)\]$/su);
      if (blockMatch) {
        const [, side2, body] = blockMatch;
        if (seen.has(side2)) throw createSyntaxError(`Duplicate tail "${side2}".`, lineNumber);
        seen.add(side2);
        sideValues[side2] = parseFishtailSpecDirectives(body, lineNumber);
        hasInlineSpec = true;
        continue;
      }
      const refMatch = trimmed.match(/^(top|bottom)\s*:\s*\.([\p{L}_][\p{L}\p{N}_-]*)$/u);
      if (!refMatch) throw createSyntaxError(`Invalid tail entry "${entry}".`, lineNumber);
      const [, side, style] = refMatch;
      if (seen.has(side)) throw createSyntaxError(`Duplicate tail "${side}".`, lineNumber);
      seen.add(side);
      sideValues[side] = style === "none" ? null : style;
    }
    if (!hasInlineSpec) {
      const tails = [];
      if (sideValues.top) tails.push(`top:${sideValues.top}`);
      if (sideValues.bottom) tails.push(`bottom:${sideValues.bottom}`);
      return tails.join(",") || "none";
    }
    return sideValues;
  }
  function validateBanxinTailReferences(banxinSetup, fishtailStyles = {}, lineNumber = 1) {
    if (!banxinSetup?.parts) return;
    const checkTailEnd = (val) => {
      if (!val || val === "none") return;
      if (typeof val === "string") {
        if (!Object.hasOwn(BUILT_IN_FISHTAILS, val) && !Object.hasOwn(fishtailStyles, val)) {
          throw createSyntaxError(`Unknown fishtail ".${val}". Define it in \\setup[fishtail] or use a built-in preset.`, lineNumber);
        }
        return;
      }
      if (typeof val === "object") {
        validateFishtailSpec(val, lineNumber, fishtailStyles);
      }
    };
    for (const part of banxinSetup.parts) {
      const tail = part?.tail;
      if (!tail || tail === "none") continue;
      if (typeof tail === "string") {
        for (const seg of tail.split(",")) {
          const m = seg.trim().match(/^(?:top|bottom):(.+)$/u);
          if (m) checkTailEnd(m[1].trim());
        }
      } else if (typeof tail === "object") {
        checkTailEnd(tail.top);
        checkTailEnd(tail.bottom);
      }
    }
  }
  var BANXIN_SLOT_SCHEMA = {
    text: bracedTextField({ validate: (t2, ln) => mapMetadataReferences(t2, () => "", ln) }),
    valign: enumField(["top", "center", "bottom"]),
    spacing: enumField(["em", "bounds", "metrics"]),
    step: numberField({ signed: true, min: -0.5 })
  };
  var emptyBanxinSlot = () => ({ text: "", valign: "center", spacing: "em", step: 0 });
  var emptyBanxinXiangbi = () => ({ style: "none" });
  function parseBanxinXiangbi(value, lineNumber, nested = false) {
    const source = value.trim();
    if (!nested) {
      const match = source.match(/^\.(none|thin|thick)$/u);
      if (!match) {
        throw createSyntaxError("Use xiangbi:.none (or .thin, .thick), or xiangbi[width:0.3 .banxin.width;].", lineNumber);
      }
      return { style: match[1] };
    }
    const entries = splitTopLevelStatements(source);
    if (!entries.length) {
      throw createSyntaxError('xiangbi[...] requires "style:" or "width:".', lineNumber);
    }
    let style = null;
    let widthRef = null;
    for (const entry of entries) {
      const kv = entry.trim().match(/^(style|width)\s*:\s*(.+)$/u);
      if (!kv) throw createSyntaxError(`Invalid xiangbi entry "${entry}".`, lineNumber);
      const [, key, rawVal] = kv;
      if (key === "style") {
        if (style !== null) throw createSyntaxError('Duplicate xiangbi "style".', lineNumber);
        const m = rawVal.trim().match(/^\.(none|thin|thick)$/u);
        if (!m) throw createSyntaxError("xiangbi style must be .none, .thin, or .thick.", lineNumber);
        style = m[1];
      } else {
        if (widthRef !== null) throw createSyntaxError('Duplicate xiangbi "width".', lineNumber);
        const m = rawVal.trim().match(/^(\d+(?:\.\d+)?|\.\d+)\s*\.\s*(banxin\.width|geometry\.outerstroke)$/u);
        if (m) {
          const factor = Number(m[1]);
          const target = m[2];
          if (!Number.isFinite(factor) || factor <= 0) {
            throw createSyntaxError("xiangbi width factor must be positive.", lineNumber);
          }
          if (target === "banxin.width" && factor > 0.8) {
            throw createSyntaxError("xiangbi width factor for .banxin.width must be <= 0.8.", lineNumber);
          }
          if (target === "geometry.outerstroke" && factor < 1) {
            throw createSyntaxError("xiangbi width factor for .geometry.outerstroke must be >= 1.", lineNumber);
          }
          widthRef = { target, factor };
        } else {
          widthRef = parseLengthValue(rawVal, lineNumber, "xiangbi width", { positive: true });
        }
      }
    }
    const resolvedStyle = style ?? (widthRef != null ? "thick" : "none");
    if (widthRef != null && resolvedStyle !== "thick") {
      throw createSyntaxError('xiangbi "width" is only allowed when style is .thick.', lineNumber);
    }
    if (typeof widthRef === "number") {
      return { style: resolvedStyle, width: widthRef };
    }
    return widthRef ? { style: resolvedStyle, widthRef } : { style: resolvedStyle };
  }
  function validateBanxinPart(part, lineNumber = 0) {
    const err = (msg) => lineNumber ? createSyntaxError(msg, lineNumber) : new Error(msg);
    if (part.full?.text && (part.both?.text || part.left?.text || part.right?.text)) {
      throw err('"full" may not be combined with "both", "left", or "right".');
    }
    if (part.both?.text && (part.left?.text || part.right?.text)) {
      throw err('"both" may not be combined with "left" or "right".');
    }
    const xiangbiStyle = part.xiangbi?.style ?? "none";
    if (xiangbiStyle !== "none") {
      const hasTail = typeof part.tail === "string" ? part.tail !== "none" : Boolean(part.tail && (part.tail.top || part.tail.bottom));
      if (hasTail) {
        throw err("A banxin part with a fishtail cannot use xiangbi.");
      }
      if (part.full?.text) {
        throw err('A banxin part with xiangbi cannot use "full" text; use "both", "left", and/or "right".');
      }
    }
  }
  function parseBanxinTextSlotDirectives(slotSource, slotKey, lineNumber) {
    return parseDirectiveBlock(slotSource, BANXIN_SLOT_SCHEMA, lineNumber, `banxin ${slotKey}`, {
      initial: emptyBanxinSlot,
      validate(slot, ln) {
        if (!slot.text) {
          throw createSyntaxError(`banxin ${slotKey}[...] requires a "text:{...}" entry.`, ln);
        }
      }
    });
  }
  var BANXIN_PART_SCHEMA = {
    tail: {
      apply(value, out, ln) {
        out.tail = parseBanxinTail(value, ln);
      }
    },
    xiangbi: {
      apply(value, out, ln) {
        out.xiangbi = parseBanxinXiangbi(value, ln);
      }
    },
    full: blockField((c, ln) => parseBanxinTextSlotDirectives(c, "full", ln)),
    both: blockField((c, ln) => parseBanxinTextSlotDirectives(c, "both", ln)),
    left: blockField((c, ln) => parseBanxinTextSlotDirectives(c, "left", ln)),
    right: blockField((c, ln) => parseBanxinTextSlotDirectives(c, "right", ln))
  };
  function parseBanxinPartDirectives(sourceText, lineNumber) {
    const dottedTailFragments = [];
    const dottedXiangbiFragments = [];
    const indexedBlocks = [
      {
        pattern: /^tail\s*\[(.*)\]$/su,
        seenKey: () => "tail",
        label: () => "tail",
        apply(m, out, ln) {
          dottedTailFragments.push(m[1]);
        }
      },
      {
        pattern: /^tail\.([\s\S]+)$/u,
        seenKey: () => `tail-dot:${dottedTailFragments.length}`,
        label: () => "tail",
        apply(m) {
          dottedTailFragments.push(m[1].trim());
        }
      },
      {
        pattern: /^xiangbi\s*\[(.*)\]$/su,
        seenKey: () => "xiangbi",
        label: () => "xiangbi",
        apply(m) {
          dottedXiangbiFragments.push(m[1]);
        }
      },
      {
        pattern: /^xiangbi\.([\s\S]+)$/u,
        seenKey: () => `xiangbi-dot:${dottedXiangbiFragments.length}`,
        label: () => "xiangbi",
        apply(m) {
          dottedXiangbiFragments.push(m[1].trim());
        }
      }
    ];
    return parseDirectiveBlock(sourceText, BANXIN_PART_SCHEMA, lineNumber, "banxin part", {
      allowEmpty: true,
      indexedBlocks,
      initial: () => ({
        tail: "none",
        xiangbi: emptyBanxinXiangbi(),
        full: emptyBanxinSlot(),
        both: emptyBanxinSlot(),
        left: emptyBanxinSlot(),
        right: emptyBanxinSlot()
      }),
      validate(part, ln) {
        if (dottedTailFragments.length) {
          part.tail = parseBanxinTail(dottedTailFragments.join("\n"), ln, true);
        }
        if (dottedXiangbiFragments.length) {
          part.xiangbi = parseBanxinXiangbi(dottedXiangbiFragments.join("\n"), ln, true);
        }
        validateBanxinPart(part, ln);
      }
    });
  }
  var BANXIN_TEXT_STYLE_SCHEMA = {
    font: dottedIdentField(),
    size: lengthField({ positive: true, allowRef: true })
  };
  var BANXIN_TYPOGRAPHY_SCHEMA = {
    font: dottedIdentField(),
    full: blockField((c, ln) => parseDirectiveBlock(c, BANXIN_TEXT_STYLE_SCHEMA, ln, "banxin text full")),
    half: blockField((c, ln) => parseDirectiveBlock(c, BANXIN_TEXT_STYLE_SCHEMA, ln, "banxin text half"))
  };
  function parseBanxinTypography(source, lineNumber) {
    const styles = parseDirectiveBlock(source, BANXIN_TYPOGRAPHY_SCHEMA, lineNumber, "banxin text");
    return expandTextFont(styles, ["full", "half"]);
  }
  var BANXIN_SETUP_SCHEMA = {
    text: blockField(parseBanxinTypography),
    width: lengthField({ positive: true }),
    ratios: {
      parse(value, lineNumber) {
        const m = value.match(/^\[\s*([\s\S]*?)\s*\]$/u);
        if (!m || !/^(?:\d+(?:\.\d+)?|\.\d+)(?:\s*,\s*(?:\d+(?:\.\d+)?|\.\d+)){0,4}$/u.test(m[1])) {
          throw createSyntaxError('"ratios" must be a bracketed list of 1 to 5 positive numbers, e.g. ratios: [2, 4, 2].', lineNumber);
        }
        const ratios = m[1].split(",").map((v) => Number(v.trim()));
        if (!ratios.length || ratios.some((v) => !Number.isFinite(v) || v <= 0)) {
          throw createSyntaxError('"ratios" must contain positive numbers.', lineNumber);
        }
        return ratios;
      }
    }
  };
  function parseBanxinSetupDirectives(sourceText, lineNumber, partial = false) {
    const seenParts = /* @__PURE__ */ new Set();
    const indexedBlocks = [
      {
        pattern: /^part\s*\[([1-5](?:\s*,\s*[1-5])*)\]\s*\[(.*)\]$/su,
        seenKey: (m) => `part:${m[1]}:${seenParts.size}`,
        label: (m) => `part[${m[1]}]`,
        apply(m, setup2, ln) {
          const indices = m[1].split(",").map((v) => Number(v.trim()) - 1);
          const parsedPart = parseBanxinPartDirectives(m[2], ln);
          let valueToStore = parsedPart;
          if (partial) {
            const explicit = {};
            for (const field of splitTopLevelStatements(m[2])) {
              const key = field.match(/^(tail|xiangbi|full|both|left|right)\b/u)?.[1];
              if (key) {
                explicit[key] = parsedPart[key];
                if (key !== "tail" && key !== "xiangbi" && !/\bvalign\s*:/u.test(field)) delete explicit[key].valign;
              }
            }
            valueToStore = explicit;
          }
          for (const partIndex of indices) {
            if (seenParts.has(partIndex)) {
              throw createSyntaxError(`Duplicate "part[${partIndex + 1}]" directive in \\setup[banxin].`, ln);
            }
            seenParts.add(partIndex);
            setup2.parts[partIndex] = structuredClone(valueToStore);
          }
        }
      }
    ];
    const setup = parseDirectiveBlock(sourceText, BANXIN_SETUP_SCHEMA, lineNumber, "\\setup[banxin]", {
      indexedBlocks,
      initial: () => ({ ratios: null, parts: [] })
    });
    if (partial) {
      if (Object.hasOwn(setup, "width")) {
        throw createSyntaxError("Named banxin configurations cannot change physical width.", lineNumber);
      }
      if (!setup.ratios) delete setup.ratios;
      return setup;
    }
    if (!(setup.width > 0)) throw createSyntaxError("\\setup[banxin] requires a positive width.", lineNumber);
    if (!setup.ratios) {
      throw createSyntaxError('\\setup[banxin] requires a "ratios:" directive.', lineNumber);
    }
    if (setup.parts.length > setup.ratios.length) {
      throw createSyntaxError("Banxin part count may not exceed the number of ratios.", lineNumber);
    }
    setup.parts = Array.from({ length: setup.ratios.length }, (_value, index) => setup.parts[index] ?? {
      tail: "none",
      xiangbi: emptyBanxinXiangbi(),
      full: emptyBanxinSlot(),
      both: emptyBanxinSlot(),
      left: emptyBanxinSlot(),
      right: emptyBanxinSlot()
    });
    return setup;
  }
  function isBanxinSetupLine(rawLine) {
    return /^\s*\\banxinsetup\[/u.test(rawLine);
  }
  function parseBanxinSetupBlock(lines, startIndex) {
    const block = readTopLevelBracketBlock(lines, startIndex, "banxinsetup");
    return {
      banxinSetup: parseBanxinSetupDirectives(block.content, startIndex + 1),
      endIndex: block.endIndex
    };
  }

  // engine/layout/presentation.js
  function mergeSettings(base, override) {
    const result = structuredClone(base ?? {});
    for (const [key, value] of Object.entries(override ?? {})) result[key] = value && typeof value === "object" && !Array.isArray(value) ? mergeSettings(result[key], value) : structuredClone(value);
    return result;
  }
  function mergeBanxin(base, override) {
    if (!override) return structuredClone(base);
    if (!base) throw new Error("Named banxin settings require an unnamed banxin configuration.");
    const result = mergeSettings(base, { ...override, parts: void 0 });
    result.parts = structuredClone(base.parts);
    for (let i = 0; i < (override.parts ?? []).length; i++) {
      const part = override.parts[i];
      if (!part) continue;
      const previous = result.parts[i] ?? { tail: "none", xiangbi: emptyBanxinXiangbi(), full: emptyBanxinSlot(), both: emptyBanxinSlot(), left: emptyBanxinSlot(), right: emptyBanxinSlot() };
      if (part.full) for (const k of ["both", "left", "right"]) previous[k] = emptyBanxinSlot();
      else if (part.both) for (const k of ["full", "left", "right"]) previous[k] = emptyBanxinSlot();
      else if (part.left || part.right) for (const k of ["full", "both"]) previous[k] = emptyBanxinSlot();
      result.parts[i] = mergeSettings(previous, part);
      validateBanxinPart(result.parts[i]);
    }
    if (result.parts.length > result.ratios.length) throw new Error("Banxin part count exceeds its ratios.");
    while (result.parts.length < result.ratios.length) result.parts.push({ tail: "none", xiangbi: emptyBanxinXiangbi(), full: emptyBanxinSlot(), both: emptyBanxinSlot(), left: emptyBanxinSlot(), right: emptyBanxinSlot() });
    return result;
  }
  function resolvePresentation(document2, name = "default", juanLayout = null) {
    const profile = name === "default" ? {} : document2.profiles?.[name];
    if (!profile) throw new Error(`Unknown profile "${name}".`);
    const lookup = (kind, key) => {
      const table = kind === "layout" ? document2.layouts : kind === "banxin" ? document2.banxinStyles : document2.headingStyles?.[kind];
      if (key && !Object.hasOwn(table ?? {}, key)) throw new Error(`Unknown ${kind} configuration "${key}".`);
      return key ? table[key] : {};
    };
    const layoutOverrides = mergeSettings(
      mergeSettings(lookup("layout", profile.layout), profile.layoutOverrides),
      lookup("layout", juanLayout)
    );
    const heading = (kind) => {
      const settings = mergeSettings(
        { break: "column", resetleaf: false, repeatopening: "none" },
        mergeSettings(
          mergeSettings(document2.headingDefaults?.[kind], lookup(kind, profile[kind])),
          profile[`${kind}Overrides`]
        )
      );
      if (settings.resetleaf && settings.break !== "folio") throw new Error("resetleaf:true requires break:.folio.");
      if (settings.repeatopening === "juan" && settings.break !== "folio") throw new Error("repeatopening:.juan requires break:.folio.");
      return settings;
    };
    let banxin = profile.banxin ? mergeBanxin(document2.banxinSetup, lookup("banxin", profile.banxin)) : structuredClone(document2.banxinSetup);
    if (profile.banxinOverrides) banxin = mergeBanxin(banxin, profile.banxinOverrides);
    if (banxin && document2.fishtailStyles) banxin = { ...banxin, fishtailStyles: document2.fishtailStyles };
    return { layoutOverrides, layout: mergeSettings(document2.layoutSetup, layoutOverrides), section: heading("section"), subsection: heading("subsection"), banxin };
  }

  // engine/model/tokens.js
  var TOKEN_TYPES = {
    FULL: "full",
    HALF: "half",
    ANCHOR_RIGHT: "anchor-right",
    ANCHOR_LEFT: "anchor-left",
    NEWLINE: "newline",
    LASTCOL: "lastcol"
  };
  function isCjkText(value) {
    return /[\u3000-\u303f\u3040-\u30ff\u31f0-\u31ff\u3400-\u9fff\uf900-\ufaff\uff66-\uff9f\u{1B130}-\u{1B16F}]/u.test(String(value));
  }

  // engine/model/annotations.js
  var ANNOTATION_TYPE_ALIASES = {
    oc: "outlined-circle",
    "outlined-circle": "outlined-circle",
    fc: "filled-circle",
    "filled-circle": "filled-circle",
    os: "outlined-sesame",
    "outlined-sesame": "outlined-sesame",
    fs: "filled-sesame",
    "filled-sesame": "filled-sesame",
    ob: "outlined-bar",
    "outlined-bar": "outlined-bar",
    fb: "filled-bar",
    "filled-bar": "filled-bar",
    sl: "simple-line",
    "simple-line": "simple-line",
    line: "simple-line",
    "straight-line": "simple-line",
    pn: "simple-line",
    "proper-name": "simple-line",
    wl: "wavy-line",
    "wavy-line": "wavy-line",
    wavy: "wavy-line",
    bt: "wavy-line",
    "book-title": "wavy-line",
    dl: "double-line",
    "double-line": "double-line",
    double: "double-line",
    fe: "fisheye",
    fisheye: "fisheye",
    be: "bullseye",
    bullseye: "bullseye",
    ft: "filled-triangle",
    "filled-triangle": "filled-triangle",
    ot: "outlined-triangle",
    "outlined-triangle": "outlined-triangle",
    od: "outlined-diamond",
    "outlined-diamond": "outlined-diamond",
    fd: "filled-diamond",
    "filled-diamond": "filled-diamond",
    osq: "outlined-square",
    "outlined-square": "outlined-square",
    fsq: "filled-square",
    "filled-square": "filled-square",
    hfl: "half-filled-left",
    "half-filled-left": "half-filled-left",
    hfr: "half-filled-right",
    "half-filled-right": "half-filled-right",
    hcl: "half-circle-left",
    "half-circle-left": "half-circle-left",
    hcr: "half-circle-right",
    "half-circle-right": "half-circle-right",
    hc: "half-circle",
    "half-circle": "half-circle",
    dsl: "dashed-line",
    "dashed-line": "dashed-line",
    dtl: "dotted-line",
    "dotted-line": "dotted-line",
    ox: "outlined-box",
    "outlined-box": "outlined-box",
    fx: "filled-box",
    "filled-box": "filled-box",
    orx: "outlined-rounded-box",
    "outlined-rounded-box": "outlined-rounded-box",
    frx: "filled-rounded-box",
    "filled-rounded-box": "filled-rounded-box",
    ocx: "outlined-chamfered-box",
    "outlined-chamfered-box": "outlined-chamfered-box",
    ohx: "outlined-chamfered-box",
    "outlined-hexagon-box": "outlined-chamfered-box",
    fcx: "filled-chamfered-box",
    "filled-chamfered-box": "filled-chamfered-box",
    fhx: "filled-chamfered-box",
    "filled-hexagon-box": "filled-chamfered-box",
    ocir: "outlined-circle-box",
    "outlined-circle-box": "outlined-circle-box",
    fcir: "filled-circle-box",
    "filled-circle-box": "filled-circle-box"
  };
  function normalizeAnnotationType(rawType) {
    const key = String(rawType ?? "").trim().toLowerCase();
    return ANNOTATION_TYPE_ALIASES[key] ?? null;
  }
  var CONTINUOUS_LINE_TYPES = /* @__PURE__ */ new Set([
    "outlined-bar",
    "filled-bar",
    "simple-line",
    "wavy-line",
    "double-line",
    "dashed-line",
    "dotted-line"
  ]);
  function isContinuousLineAnnotation(type) {
    return CONTINUOUS_LINE_TYPES.has(type);
  }
  function isPointMarkAnnotation(type) {
    return Boolean(type) && !type.endsWith("-box") && !isContinuousLineAnnotation(type);
  }
  function isSidePointMark(ann) {
    return Boolean(ann) && isPointMarkAnnotation(ann.type) && !ann.center && !ann.corner;
  }
  function defaultAnnotationSide(type) {
    if (type === "outlined-bar" || type === "filled-bar") return "right";
    if (isContinuousLineAnnotation(type)) return "left";
    return "right";
  }
  var TONE_CORNER_ALIASES = Object.freeze({
    ping: "bl",
    shang: "tl",
    qu: "tr",
    ru: "br"
  });
  var CORNER_MODIFIER_ALIASES = Object.freeze({
    ".bl": "bl",
    ".ping": "bl",
    ".tl": "tl",
    ".shang": "tl",
    ".tr": "tr",
    ".qu": "tr",
    ".br": "br",
    ".ru": "br"
  });
  function normalizeToneCorner(rawModifier) {
    return CORNER_MODIFIER_ALIASES[String(rawModifier ?? "").trim().toLowerCase()] ?? null;
  }
  function annotationSlot(ann) {
    if (!ann) return null;
    if (ann.type?.endsWith("-box")) return "box";
    if (isContinuousLineAnnotation(ann.type)) return ann.side ?? defaultAnnotationSide(ann.type);
    if (ann.corner) return `corner:${ann.corner}`;
    if (ann.center) return "center";
    return ann.side ?? defaultAnnotationSide(ann.type);
  }
  function getTokenAnnotations(tokenOrModel) {
    if (!tokenOrModel) return [];
    if (Array.isArray(tokenOrModel.annotations)) return tokenOrModel.annotations;
    return tokenOrModel.annotation ? [tokenOrModel.annotation] : [];
  }

  // engine/language/meipi_parser.js
  var DEFAULT_MEIPI_SETUP = Object.freeze({
    colratio: 2.5,
    font: null,
    size: null,
    color: "#7c1823",
    rows: 6,
    gap: 0,
    sep: 6,
    linewidth: 0.8,
    overflow: "shift"
  });
  var MEIPI_POINT_MARK_NAMES = [
    "oc",
    "outlined-circle",
    "fc",
    "filled-circle",
    "os",
    "outlined-sesame",
    "fs",
    "filled-sesame",
    "ot",
    "outlined-triangle",
    "ft",
    "filled-triangle",
    "fe",
    "fisheye",
    "be",
    "bullseye"
  ];
  var NAMED_ANNOTATION_COLORS = Object.freeze({
    ".blue": "#1a4b8c",
    ".green": "#1f6f43",
    ".amber": "#b45309",
    ".purple": "#6d28d9",
    ".gray": "#57534e",
    ".grey": "#57534e"
  });
  function parseAnnotationColor(value, lineNumber) {
    const trimmed = String(value ?? "").trim();
    if (NAMED_ANNOTATION_COLORS[trimmed]) return NAMED_ANNOTATION_COLORS[trimmed];
    if (/^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/u.test(trimmed)) return trimmed;
    return parseFrameColor(trimmed, lineNumber);
  }
  var parseMeipiColor = parseAnnotationColor;
  var MEIPI_SHARED_SCHEMA = {
    font: dottedIdentField(),
    size: lengthField({ positive: true, allowRef: true }),
    color: { parse: (v, ln) => parseMeipiColor(v, ln) },
    rows: intField({ positive: true }),
    gap: lengthField({ min: 0, allowRef: true })
  };
  var MEIPI_SETUP_SCHEMA = {
    ...MEIPI_SHARED_SCHEMA,
    colratio: numberField({ positive: true }),
    sep: lengthField({ min: 0, allowRef: true }),
    linewidth: lengthField({ positive: true, allowRef: true }),
    overflow: enumField(["shift", "stack", "error"])
  };
  var MEIPI_INLINE_SCHEMA = {
    ...MEIPI_SHARED_SCHEMA,
    preset: dottedIdentField(),
    leader: boolField(),
    mark: enumField(MEIPI_POINT_MARK_NAMES, {
      map: (v) => normalizeAnnotationType(v)
    }),
    label: bracedTextField({
      validate(val, ln) {
        if (!val.trim()) throw createSyntaxError("meipi label may not be empty.", ln);
      }
    })
  };
  function parseMeipiSetup(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, MEIPI_SETUP_SCHEMA, lineNumber, "\\setup[meipi]", {
      allowEmpty: true,
      initial: () => ({})
    });
  }
  function parseMeipiInlineOptions(sourceText, lineNumber) {
    let remaining = String(sourceText ?? "").trim();
    let shorthandPreset = null;
    if (remaining) {
      const statements = splitTopLevelStatements(remaining, lineNumber);
      const firstPart = (statements[0] ?? "").trim();
      if (firstPart && !firstPart.includes(":")) {
        const normalized = firstPart.startsWith(".") ? firstPart.slice(1) : firstPart;
        if (!/^[\p{L}_][\p{L}\p{N}_-]*$/u.test(normalized)) {
          throw createSyntaxError(`Invalid meipi preset "${firstPart}".`, lineNumber);
        }
        shorthandPreset = normalized;
        remaining = statements.slice(1).join(", ");
      }
    }
    const parsed = parseDirectiveBlock(remaining, MEIPI_INLINE_SCHEMA, lineNumber, "\\meipi[...]", {
      allowEmpty: true,
      initial: () => ({}),
      validate(out, ln) {
        if (out.mark && out.label) {
          throw createSyntaxError("\\meipi cannot specify both mark and label.", ln);
        }
      }
    });
    if (shorthandPreset && !parsed.preset) {
      parsed.preset = shorthandPreset;
    }
    return parsed;
  }

  // engine/language/sidetext_sidenote_parser.js
  var DEFAULT_SIDETEXT_SETUP = Object.freeze({
    rowratio: 2.5,
    font: null,
    size: null,
    color: "#1d1a16",
    rightx: 0.86,
    leftx: 0.14,
    align: "center",
    overflow: "overhang"
  });
  var DEFAULT_SIDENOTE_SETUP = Object.freeze({
    rowratio: 2.5,
    font: null,
    size: null,
    color: "#7c1823",
    rightx: 1,
    paddingtop: 4,
    paddingbottom: 4,
    collision: "warn"
  });
  function colorField() {
    return {
      type: "scalar",
      parse: (val, ln) => parseMeipiColor(val, ln)
    };
  }
  function splitLeadingPreset(sourceText, lineNumber, commandLabel) {
    let remaining = String(sourceText ?? "").trim();
    let shorthandPreset = null;
    if (remaining && !remaining.startsWith("{")) {
      const statements = splitTopLevelStatements(remaining, lineNumber);
      const firstPart = (statements[0] ?? "").trim();
      if (firstPart && !firstPart.includes(":")) {
        const normalized = firstPart.startsWith(".") ? firstPart.slice(1) : firstPart;
        if (!/^[\p{L}_][\p{L}\p{N}_-]*$/u.test(normalized)) {
          throw createSyntaxError(`Invalid ${commandLabel} preset "${firstPart}".`, lineNumber);
        }
        shorthandPreset = normalized;
        remaining = statements.slice(1).join(", ");
      }
    }
    return { shorthandPreset, remaining };
  }
  var SIDETEXT_SHARED_SCHEMA = {
    rowratio: numberField({ positive: true }),
    font: dottedIdentField(),
    size: lengthField({ positive: true, allowRef: true }),
    color: colorField(),
    rightx: numberField({ min: 0, max: 1 }),
    leftx: numberField({ min: 0, max: 1 }),
    align: enumField(["center", "top", "bottom"]),
    overflow: enumField(["overhang", "stretch"])
  };
  var SIDETEXT_INLINE_SCHEMA = {
    ...SIDETEXT_SHARED_SCHEMA,
    preset: dottedIdentField(),
    right: bracedTextField({
      validate(val, ln) {
        if (!val.trim()) throw createSyntaxError("\\sidetext right gloss may not be empty.", ln);
      }
    }),
    r: bracedTextField({
      target: "right",
      validate(val, ln) {
        if (!val.trim()) throw createSyntaxError("\\sidetext right gloss may not be empty.", ln);
      }
    }),
    left: bracedTextField({
      validate(val, ln) {
        if (!val.trim()) throw createSyntaxError("\\sidetext left gloss may not be empty.", ln);
      }
    }),
    l: bracedTextField({
      target: "left",
      validate(val, ln) {
        if (!val.trim()) throw createSyntaxError("\\sidetext left gloss may not be empty.", ln);
      }
    })
  };
  function parseSidetextSetup(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, SIDETEXT_SHARED_SCHEMA, lineNumber, "\\setup[sidetext]", {
      allowEmpty: true,
      initial: () => ({})
    });
  }
  function parseSidetextInlineOptions(sourceText, lineNumber) {
    const trimmed = String(sourceText ?? "").trim();
    if (trimmed.startsWith("{")) {
      const braced = parseBraceArgument(trimmed, 0);
      if (braced && braced.nextIndex === trimmed.length) {
        if (!braced.value.trim()) {
          throw createSyntaxError("\\sidetext gloss may not be empty.", lineNumber);
        }
        return { right: braced.value };
      }
    }
    const { shorthandPreset, remaining } = splitLeadingPreset(trimmed, lineNumber, "sidetext");
    if (remaining.startsWith("{")) {
      const braced = parseBraceArgument(remaining, 0);
      if (braced && braced.nextIndex === remaining.length) {
        if (!braced.value.trim()) {
          throw createSyntaxError("\\sidetext gloss may not be empty.", lineNumber);
        }
        return {
          ...shorthandPreset ? { preset: shorthandPreset } : {},
          right: braced.value
        };
      }
    }
    const parsed = parseDirectiveBlock(remaining, SIDETEXT_INLINE_SCHEMA, lineNumber, "\\sidetext[...]", {
      allowEmpty: true,
      initial: () => ({})
    });
    if (shorthandPreset && !parsed.preset) {
      parsed.preset = shorthandPreset;
    }
    if (!parsed.right && !parsed.left) {
      throw createSyntaxError("\\sidetext[...] requires at least one gloss (e.g. [{...}] or right:{...}; / left:{...};).", lineNumber);
    }
    return parsed;
  }
  var SIDENOTE_SHARED_SCHEMA = {
    rowratio: numberField({ positive: true }),
    font: dottedIdentField(),
    size: lengthField({ positive: true, allowRef: true }),
    color: colorField(),
    rightx: numberField({ min: 0, max: 1.5 }),
    paddingtop: lengthField({ min: 0, allowRef: true }),
    paddingbottom: lengthField({ min: 0, allowRef: true }),
    collision: enumField(["warn", "overlap", "shift"])
  };
  var SIDENOTE_INLINE_SCHEMA = {
    ...SIDENOTE_SHARED_SCHEMA,
    preset: dottedIdentField()
  };
  function parseSidenoteSetup(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, SIDENOTE_SHARED_SCHEMA, lineNumber, "\\setup[sidenote]", {
      allowEmpty: true,
      initial: () => ({})
    });
  }
  function parseSidenoteInlineOptions(sourceText, lineNumber) {
    const { shorthandPreset, remaining } = splitLeadingPreset(sourceText, lineNumber, "sidenote");
    const parsed = parseDirectiveBlock(remaining, SIDENOTE_INLINE_SCHEMA, lineNumber, "\\sidenote[...]", {
      allowEmpty: true,
      initial: () => ({})
    });
    if (shorthandPreset && !parsed.preset) {
      parsed.preset = shorthandPreset;
    }
    return parsed;
  }

  // engine/language/inline.js
  function parseDoubleColumnVariant(variantValue, lineNumber) {
    if (variantValue === null || variantValue === "") {
      return "balanced";
    }
    if (variantValue === ".flow") {
      return "flow";
    }
    throw createSyntaxError(`Invalid \\dcol option "${variantValue}".`, lineNumber);
  }
  function resolveSingleColumnType(commandName, sideValue, lineNumber) {
    if (commandName === "hcol") {
      if (sideValue === ".left" || sideValue === ".l") {
        return TOKEN_TYPES.ANCHOR_LEFT;
      }
      if (sideValue === ".right" || sideValue === ".r") {
        return TOKEN_TYPES.ANCHOR_RIGHT;
      }
      throw createSyntaxError(
        sideValue ? `Invalid \\hcol option "${sideValue}".` : "\\hcol requires [.left]/[.l] or [.right]/[.r].",
        lineNumber
      );
    }
    throw createSyntaxError(`Unknown command \\${commandName}.`, lineNumber);
  }
  var nextAnnotationSpanId = 1;
  var nextSidetextSpanId = 1;
  var NOTE_DISALLOWED_COMMANDS = /* @__PURE__ */ new Set([
    "text",
    "small",
    "sm",
    "dcol",
    "hcol",
    "lcol",
    "rcol",
    "tai",
    "nuotai",
    "lastcol",
    "pushup",
    "meipi",
    "sidenote",
    "sidetext"
  ]);
  function isAnchorableToken(token) {
    return token && token.type !== TOKEN_TYPES.NEWLINE && token.type !== TOKEN_TYPES.LASTCOL;
  }
  function attachMeipiToToken(token, entry) {
    if (!token.meipiNotes) {
      token.meipiNotes = [];
    }
    token.meipiNotes.push(entry);
    const { mark, label, color } = entry.options;
    if (mark || label) {
      const ann = {
        type: mark ?? "meipi-label",
        spanId: nextAnnotationSpanId++,
        ...label ? { label } : {},
        ...color ? { color } : {}
      };
      const nextSlot = annotationSlot(ann);
      const existing = token.annotations ?? (token.annotation ? [token.annotation] : []);
      if (existing.some((item) => annotationSlot(item) === nextSlot || item.type?.endsWith("-box"))) {
        throw createSyntaxError("Meipi mark/label conflicts with existing annotation on anchor character.", entry.lineNumber);
      }
      token.annotations = [...existing, ann];
      if (!token.annotation) {
        token.annotation = ann;
      }
    }
  }
  function attachSidenoteToToken(token, entry) {
    if (!token.sidenotes) token.sidenotes = [];
    token.sidenotes.push(entry);
  }
  function flushPendingNotes(tokens, pendingMeipi, pendingSidenotes, startIndex = 0) {
    if (!pendingMeipi.length && !pendingSidenotes.length) return;
    const anchor = tokens.slice(startIndex).find(isAnchorableToken);
    if (!anchor) return;
    for (const entry of pendingMeipi) {
      attachMeipiToToken(anchor, entry);
    }
    pendingMeipi.length = 0;
    for (const entry of pendingSidenotes) {
      attachSidenoteToToken(anchor, entry);
    }
    pendingSidenotes.length = 0;
  }
  function createInlineParseContext(overrides = {}) {
    return {
      mode: "top",
      defaultTokenType: TOKEN_TYPES.FULL,
      defaultTokenMeta: {},
      sizeVariant: "normal",
      commandName: "paragraph",
      textStyle: {},
      annotations: [],
      noteCounters: { meipi: 0, sidenote: 0, sidetext: 0 },
      ...overrides
    };
  }
  function parseWrappedInline(sourceText, cursor, lineNumber, name, { requireBracket = false, optionalBracket = false, makeContext }) {
    let bracketValue = null;
    if (requireBracket || optionalBracket) {
      const bracket = parseBracketArgument(sourceText, cursor);
      if (requireBracket && !bracket) {
        throw createSyntaxError(
          name === "m" ? "\\m requires a bracketed annotation style (e.g. \\m[o]{...} or \\m[,]{...})." : `\\${name} requires a bracketed option.`,
          lineNumber
        );
      }
      if (sourceText[cursor] === "[" && !bracket) {
        throw createSyntaxError(`Unmatched bracket in \\${name} option.`, lineNumber);
      }
      bracketValue = bracket?.value ?? null;
      cursor = bracket?.nextIndex ?? cursor;
    }
    const content = parseBraceArgument(sourceText, cursor);
    if (!content) {
      throw createSyntaxError(`\\${name} requires braced content.`, lineNumber);
    }
    const nested = parseInlineText(content.value, lineNumber, makeContext(bracketValue));
    if (!nested.length) {
      throw createSyntaxError(`\\${name} requires braced content with at least one renderable character.`, lineNumber);
    }
    return { tokens: nested, nextIndex: content.nextIndex };
  }
  function parseInlineText(sourceText, lineNumber, context = createInlineParseContext()) {
    const tokens = [];
    const pendingLeadingMeipi = [];
    const pendingLeadingSidenotes = [];
    let index = 0;
    while (index < sourceText.length) {
      const character = String.fromCodePoint(sourceText.codePointAt(index));
      const charMeta = () => ({
        ...context.defaultTokenMeta,
        sizeVariant: context.sizeVariant,
        ...context.annotations?.length ? { annotations: context.annotations, annotation: context.annotations[0] } : {},
        ...Object.keys(context.textStyle ?? {}).length ? { textStyle: context.textStyle } : {}
      });
      if (character === "\\" && ESCAPABLE.has(sourceText[index + 1])) {
        const startIndex2 = tokens.length;
        pushCharacterTokens(tokens, sourceText[index + 1], context.defaultTokenType, charMeta(), lineNumber);
        flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
        index += 2;
        continue;
      }
      if (character === "\\" && /[A-Za-z]/.test(sourceText[index + 1] || "")) {
        const { name, nextIndex } = readCommandName(sourceText, index + 1);
        let cursor = nextIndex;
        const spec = commands_default[name];
        if (spec?.inlineError) {
          throw createSyntaxError(spec.inlineError, lineNumber);
        }
        if ((context.mode === "meipi" || context.mode === "sidenote") && NOTE_DISALLOWED_COMMANDS.has(name)) {
          throw createSyntaxError(`\\${name} is not allowed inside \\${context.mode}.`, lineNumber);
        }
        if (name === "sidetext") {
          if (context.mode !== "top" && context.mode !== "annotation") {
            throw createSyntaxError("\\sidetext is not allowed inside nested note/gloss commands.", lineNumber);
          }
          const bracket = parseBracketArgument(sourceText, cursor);
          if (!bracket) {
            throw createSyntaxError("\\sidetext requires a bracketed gloss (e.g. \\sidetext[{...}]{base}).", lineNumber);
          }
          const options = parseSidetextInlineOptions(bracket.value, lineNumber);
          cursor = bracket.nextIndex;
          const content = parseBraceArgument(sourceText, cursor);
          if (!content) {
            throw createSyntaxError("\\sidetext requires braced base text.", lineNumber);
          }
          const sidetextNoteIndex = context.noteCounters.sidetext++;
          const baseTokens = parseInlineText(
            content.value,
            lineNumber,
            createInlineParseContext({
              ...context,
              mode: "sidetext",
              commandName: "\\sidetext"
            })
          );
          const anchorable = baseTokens.filter(isAnchorableToken);
          if (!anchorable.length) {
            throw createSyntaxError("\\sidetext requires braced base text with at least one renderable character.", lineNumber);
          }
          const sidetextSpan = {
            id: nextSidetextSpanId++,
            noteIndex: sidetextNoteIndex,
            options,
            lineNumber
          };
          for (const t2 of anchorable) {
            t2.sidetext = sidetextSpan;
          }
          const startIndex2 = tokens.length;
          tokens.push(...baseTokens);
          flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
          index = content.nextIndex;
          continue;
        }
        if (name === "sidenote") {
          if (context.mode !== "top" && context.mode !== "annotation") {
            throw createSyntaxError("\\sidenote is not allowed inside nested note/gloss commands.", lineNumber);
          }
          const bracket = parseBracketArgument(sourceText, cursor);
          if (sourceText[cursor] === "[" && !bracket) {
            throw createSyntaxError("Unmatched bracket in \\sidenote option.", lineNumber);
          }
          const options = bracket?.value != null ? parseSidenoteInlineOptions(bracket.value, lineNumber) : {};
          cursor = bracket?.nextIndex ?? cursor;
          const content = parseBraceArgument(sourceText, cursor);
          if (!content) {
            throw createSyntaxError("\\sidenote requires braced content.", lineNumber);
          }
          const sidenoteTokens = parseInlineText(
            content.value,
            lineNumber,
            createInlineParseContext({
              mode: "sidenote",
              commandName: "\\sidenote"
            })
          );
          if (!sidenoteTokens.length) {
            throw createSyntaxError("\\sidenote requires braced content with at least one renderable character.", lineNumber);
          }
          const entry = {
            noteIndex: context.noteCounters.sidenote++,
            options,
            tokens: sidenoteTokens,
            lineNumber
          };
          const prevAnchor = [...tokens].reverse().find(isAnchorableToken);
          if (prevAnchor && isAnchorableToken(tokens.at(-1))) {
            attachSidenoteToToken(prevAnchor, entry);
          } else {
            pendingLeadingSidenotes.push(entry);
          }
          index = content.nextIndex;
          continue;
        }
        if (name === "meipi") {
          if (context.mode !== "top") {
            throw createSyntaxError("\\meipi is not allowed inside nested inline commands.", lineNumber);
          }
          const bracket = parseBracketArgument(sourceText, cursor);
          if (sourceText[cursor] === "[" && !bracket) {
            throw createSyntaxError("Unmatched bracket in \\meipi option.", lineNumber);
          }
          const options = bracket?.value != null ? parseMeipiInlineOptions(bracket.value, lineNumber) : {};
          cursor = bracket?.nextIndex ?? cursor;
          const content = parseBraceArgument(sourceText, cursor);
          if (!content) {
            throw createSyntaxError("\\meipi requires braced content.", lineNumber);
          }
          const meipiTokens = parseInlineText(
            content.value,
            lineNumber,
            createInlineParseContext({
              mode: "meipi",
              commandName: "\\meipi"
            })
          );
          if (!meipiTokens.length) {
            throw createSyntaxError("\\meipi requires braced content with at least one renderable character.", lineNumber);
          }
          const entry = {
            noteIndex: context.noteCounters.meipi++,
            options,
            tokens: meipiTokens,
            lineNumber
          };
          const prevAnchor = [...tokens].reverse().find(isAnchorableToken);
          if (prevAnchor && isAnchorableToken(tokens.at(-1))) {
            attachMeipiToToken(prevAnchor, entry);
          } else {
            pendingLeadingMeipi.push(entry);
          }
          index = content.nextIndex;
          continue;
        }
        if (name === "text") {
          while (/\s/u.test(sourceText[cursor] ?? "") && cursor < sourceText.length) cursor++;
          const options = parseBracketArgument(sourceText, cursor);
          if (!options || options.value == null) throw createSyntaxError("Text declarations require \\text[...].", lineNumber);
          context.textStyle = inheritSettings(context.textStyle, parseTextDirectives(options.value, lineNumber));
          index = options.nextIndex;
          continue;
        }
        if (name === "dcol" || name === "hcol" || name === "lcol" || name === "rcol") {
          if (context.mode !== "top") {
            throw createSyntaxError(`${context.commandName} content may not contain nested placement commands.`, lineNumber);
          }
          const wrapped = parseWrappedInline(sourceText, cursor, lineNumber, name, {
            optionalBracket: name === "dcol" || name === "hcol",
            makeContext: (opt) => createInlineParseContext({
              mode: "annotation",
              defaultTokenType: name === "dcol" ? TOKEN_TYPES.HALF : name === "lcol" ? TOKEN_TYPES.ANCHOR_LEFT : name === "rcol" ? TOKEN_TYPES.ANCHOR_RIGHT : resolveSingleColumnType(name, opt, lineNumber),
              defaultTokenMeta: name === "dcol" ? { smallVariant: parseDoubleColumnVariant(opt, lineNumber) } : {},
              sizeVariant: context.sizeVariant,
              textStyle: context.textStyle,
              noteCounters: context.noteCounters,
              commandName: `\\${name}`
            })
          });
          const startIndex2 = tokens.length;
          tokens.push(...wrapped.tokens);
          flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
          index = wrapped.nextIndex;
          continue;
        }
        if (name === "small" || name === "sm") {
          if (context.sizeVariant === "small") {
            throw createSyntaxError(`Nested \\${name} is not allowed.`, lineNumber);
          }
          const wrapped = parseWrappedInline(sourceText, cursor, lineNumber, name, {
            makeContext: () => createInlineParseContext({ ...context, sizeVariant: "small" })
          });
          const startIndex2 = tokens.length;
          tokens.push(...wrapped.tokens);
          flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
          index = wrapped.nextIndex;
          continue;
        }
        if (name === "m") {
          const wrapped = parseWrappedInline(sourceText, cursor, lineNumber, name, {
            requireBracket: true,
            makeContext: (opt) => {
              const splitTopLevel = (str, delimiter) => {
                const out = [];
                let depth = 0;
                let buf = "";
                for (const ch of str) {
                  if (ch === "[") depth += 1;
                  else if (ch === "]" && depth > 0) depth -= 1;
                  if (ch === delimiter && depth === 0) {
                    if (buf.trim()) out.push(buf.trim());
                    buf = "";
                  } else {
                    buf += ch;
                  }
                }
                if (buf.trim()) out.push(buf.trim());
                return out;
              };
              const parseSingleSpec = (specText) => {
                const parts = splitTopLevel(specText, ",");
                const rawType = specText.trim() === "," ? "," : parts[0] ?? "";
                const toneCorner = TONE_CORNER_ALIASES[rawType.toLowerCase()] ?? null;
                let annotationType = toneCorner ? "outlined-circle" : normalizeAnnotationType(rawType);
                if (!annotationType) {
                  throw createSyntaxError(`Unknown annotation style "${rawType}" in \\m[...].`, lineNumber);
                }
                let side = null;
                let center = false;
                let corner = toneCorner;
                let color = null;
                if (specText.trim() !== ",") {
                  for (const part of parts.slice(1)) {
                    const cornerMod = normalizeToneCorner(part);
                    if (part === ".l" || part === ".left") {
                      if (side != null) throw createSyntaxError("Duplicate side modifier in \\m[...].", lineNumber);
                      if (center || corner != null) throw createSyntaxError("Cannot combine side (.l/.r) with .c or corner modifier in \\m[...].", lineNumber);
                      side = "left";
                    } else if (part === ".r" || part === ".right") {
                      if (side != null) throw createSyntaxError("Duplicate side modifier in \\m[...].", lineNumber);
                      if (center || corner != null) throw createSyntaxError("Cannot combine side (.l/.r) with .c or corner modifier in \\m[...].", lineNumber);
                      side = "right";
                    } else if (part === ".c" || part === ".center") {
                      if (center) throw createSyntaxError("Duplicate center modifier in \\m[...].", lineNumber);
                      if (corner || side != null) throw createSyntaxError("Cannot combine .c with side or corner modifier in \\m[...].", lineNumber);
                      center = true;
                    } else if (cornerMod) {
                      if (corner != null) throw createSyntaxError("Duplicate corner modifier in \\m[...].", lineNumber);
                      if (center || side != null) throw createSyntaxError("Cannot combine corner with side or .c modifier in \\m[...].", lineNumber);
                      corner = cornerMod;
                    } else if (!color) {
                      color = parseAnnotationColor(part, lineNumber);
                    } else {
                      throw createSyntaxError(`Unexpected option "${part}" in \\m[...].`, lineNumber);
                    }
                  }
                }
                if (side != null && !isContinuousLineAnnotation(annotationType) && !isPointMarkAnnotation(annotationType)) {
                  throw createSyntaxError("Side modifier (.l/.r) is not supported for box annotations.", lineNumber);
                }
                if (center && !isPointMarkAnnotation(annotationType)) {
                  throw createSyntaxError("Center modifier (.c/.center) is only supported for point mark annotations.", lineNumber);
                }
                if (corner != null && !isPointMarkAnnotation(annotationType)) {
                  throw createSyntaxError("Corner modifier is only supported for point mark annotations.", lineNumber);
                }
                if (annotationType === "half-circle") {
                  annotationType = corner === "bl" || corner === "tl" ? "half-circle-left" : "half-circle-right";
                }
                return {
                  type: annotationType,
                  spanId: nextAnnotationSpanId++,
                  ...isContinuousLineAnnotation(annotationType) || !center && !corner && isPointMarkAnnotation(annotationType) ? { side: side ?? defaultAnnotationSide(annotationType) } : {},
                  ...center ? { center: true } : {},
                  ...corner ? { corner } : {},
                  ...color ? { color } : {}
                };
              };
              if (opt.includes(";")) {
                throw createSyntaxError('Use "+" instead of ";" to combine multiple marks in \\m[...].', lineNumber);
              }
              const specs = opt.trim() === "," ? [","] : splitTopLevel(opt, "+");
              if (specs.length === 0) {
                throw createSyntaxError("Empty annotation specification in \\m[...].", lineNumber);
              }
              const canStack = (a, b) => isSidePointMark(a) && isSidePointMark(b) && annotationSlot(a) === annotationSlot(b);
              const nextAnnotations = [...context.annotations ?? []];
              for (const spec2 of specs) {
                const nextAnn = parseSingleSpec(spec2);
                const nextSlot = annotationSlot(nextAnn);
                if (nextAnnotations.some(
                  (existing) => !canStack(existing, nextAnn) && annotationSlot(existing) === nextSlot || existing.type.endsWith("-box") || nextAnn.type.endsWith("-box")
                )) {
                  throw createSyntaxError("Conflicting nested \\m is not allowed.", lineNumber);
                }
                nextAnnotations.push(nextAnn);
              }
              return createInlineParseContext({
                ...context,
                annotations: nextAnnotations
              });
            }
          });
          const startIndex2 = tokens.length;
          tokens.push(...wrapped.tokens);
          flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
          index = wrapped.nextIndex;
          continue;
        }
        if (name === "nuotai") {
          const startIndex2 = tokens.length;
          pushCharacterTokens(tokens, "\u3000", context.defaultTokenType, charMeta(), lineNumber);
          flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
          index = cursor;
          continue;
        }
        if (name === "tai") {
          const bracket = parseBracketArgument(sourceText, cursor);
          let level = 0;
          if (bracket?.value != null) {
            level = Number(bracket.value.trim());
            if (!Number.isInteger(level) || level < 0 || level > 3) {
              throw createSyntaxError(`\\tai level must be 0, 1, 2, or 3 (got "${bracket.value.trim()}").`, lineNumber);
            }
            index = bracket.nextIndex;
          } else {
            index = bracket?.nextIndex ?? cursor;
          }
          tokens.push({ type: TOKEN_TYPES.NEWLINE, pushup: level });
          continue;
        }
        if (name === "newline" || name === "lastcol") {
          tokens.push(createTokenDescriptor(name === "newline" ? TOKEN_TYPES.NEWLINE : TOKEN_TYPES.LASTCOL, null, { source: `\\${name}` }));
          index = cursor;
          continue;
        }
        throw createSyntaxError(`Unknown command \\${name}.`, lineNumber);
      }
      if (character === "{") {
        const scoped = parseBraceArgument(sourceText, index);
        if (!scoped) throw createSyntaxError("Unmatched opening brace in content scope.", lineNumber);
        const startIndex2 = tokens.length;
        tokens.push(...parseInlineText(scoped.value, lineNumber, { ...context }));
        flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex2);
        index = scoped.nextIndex;
        continue;
      }
      if (character === "}") throw createSyntaxError("Unmatched closing brace in content scope.", lineNumber);
      const startIndex = tokens.length;
      pushCharacterTokens(tokens, character, context.defaultTokenType, charMeta(), lineNumber);
      flushPendingNotes(tokens, pendingLeadingMeipi, pendingLeadingSidenotes, startIndex);
      index += character.length;
    }
    if (pendingLeadingMeipi.length || pendingLeadingSidenotes.length) {
      const fallbackAnchor = [...tokens].reverse().find(isAnchorableToken);
      if (!fallbackAnchor) {
        throw createSyntaxError(
          pendingLeadingMeipi.length ? "\\meipi requires an anchor character in the paragraph." : "\\sidenote requires an anchor character in the paragraph.",
          lineNumber
        );
      }
      for (const entry of pendingLeadingMeipi) {
        attachMeipiToToken(fallbackAnchor, entry);
      }
      for (const entry of pendingLeadingSidenotes) {
        attachSidenoteToToken(fallbackAnchor, entry);
      }
    }
    return tokens;
  }
  function parsePushUpPrefix(rawLine, lineNumber, maxPushUp = DEFAULT_GRID_CONFIG.reserveRows) {
    const pushUpMatch = rawLine.match(/^(\s*)\\pushup\[(.+?)\]/u);
    if (!pushUpMatch) {
      return {
        pushUp: 0,
        body: rawLine
      };
    }
    const pushUpValue = pushUpMatch[2].trim();
    if (!/^\d+$/.test(pushUpValue)) {
      throw createSyntaxError("\\pushup value must be a non-negative integer.", lineNumber);
    }
    const pushUp = Number(pushUpValue);
    if (pushUp > maxPushUp) {
      throw createSyntaxError(`\\pushup value must be between 0 and ${maxPushUp}.`, lineNumber);
    }
    let commandEndIndex = pushUpMatch[0].length;
    while (/[ \t]/u.test(rawLine[commandEndIndex] ?? "") && commandEndIndex < rawLine.length) commandEndIndex++;
    if (rawLine[commandEndIndex] === "{") {
      const contentArgument = parseBraceArgument(rawLine, commandEndIndex);
      if (!contentArgument) {
        throw createSyntaxError("Unmatched brace after \\pushup.", lineNumber);
      }
      return {
        pushUp,
        body: `${pushUpMatch[1]}${contentArgument.value}${rawLine.slice(contentArgument.nextIndex)}`
      };
    }
    return {
      pushUp,
      body: `${pushUpMatch[1]}${rawLine.slice(commandEndIndex)}`
    };
  }
  function parseTextParagraph(rawLine, directives, lineNumber, maxPushUp = DEFAULT_GRID_CONFIG.reserveRows, context = createInlineParseContext()) {
    const { pushUp, body } = parsePushUpPrefix(rawLine, lineNumber, maxPushUp);
    const tokens = parseInlineText(body, lineNumber, context);
    if (!tokens.length) {
      throw createSyntaxError("Paragraph has no renderable content.", lineNumber);
    }
    return createParagraphNode({
      pushUp,
      tokens,
      source: rawLine,
      lineNumber,
      directives
    });
  }

  // engine/language/attribution_parser.js
  var MAX_ATTRIBUTION_PARTS = 10;
  var ATTRIBUTIONS_OPTIONS_SCHEMA = {
    valign: enumField(["bottom"]),
    gap: intField({ min: 0 }),
    top: intField({ min: 0 }),
    bottom: intField({ min: 0 })
  };
  function parseAttributionsOptions(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, ATTRIBUTIONS_OPTIONS_SCHEMA, lineNumber, "\\begin{attributions}", {
      allowEmpty: true,
      initial: () => ({ valign: "top", gap: 0, top: 0, bottom: 0 })
    });
  }
  function buildAttributionPartUnits(rawText, lineNumber) {
    if (!rawText) return [];
    const tokens = parseInlineText(rawText, lineNumber);
    const units = [];
    let i = 0;
    while (i < tokens.length) {
      const tok = tokens[i];
      if (tok.type === TOKEN_TYPES.HALF) {
        const spanId = tok.annotation?.spanId ?? null;
        const run = [tok];
        while (i + 1 < tokens.length && tokens[i + 1].type === TOKEN_TYPES.HALF && (tokens[i + 1].annotation?.spanId ?? null) === spanId) {
          i += 1;
          run.push(tokens[i]);
        }
        const rows = Math.ceil(run.length / 2);
        for (let r = 0; r < rows; r++) {
          units.push({
            kind: "dcol",
            right: run[r] ?? null,
            left: run[r + rows] ?? null
          });
        }
      } else if (tok.type === TOKEN_TYPES.ANCHOR_LEFT) {
        units.push({ kind: "lcol", token: tok });
      } else if (tok.type === TOKEN_TYPES.ANCHOR_RIGHT) {
        units.push({ kind: "rcol", token: tok });
      } else {
        units.push({ kind: "full", token: tok });
      }
      i += 1;
    }
    return units;
  }
  function parseAttributionEntry(sourceText, lineNumber) {
    const statements = splitTopLevelStatements(sourceText);
    if (!statements.length) {
      throw createSyntaxError("\\entry[...] requires at least one braced part.", lineNumber);
    }
    if (statements.length > MAX_ATTRIBUTION_PARTS) {
      throw createSyntaxError(`\\entry[...] supports at most ${MAX_ATTRIBUTION_PARTS} parts.`, lineNumber);
    }
    const parts = statements.map(
      (part, idx) => parseRequiredBracedValue(part, lineNumber, `entry part ${idx + 1}`).trim()
    );
    if (!parts.some((p) => p.length > 0)) {
      throw createSyntaxError("\\entry[...] requires at least one non-empty part.", lineNumber);
    }
    const partUnits = parts.map((p) => buildAttributionPartUnits(p, lineNumber));
    return { parts, partUnits };
  }
  function isAttributionsBeginLine(rawLine) {
    return /^\s*\\begin\{attributions\}(?:\s*$|\s*\[)/u.test(rawLine);
  }
  function isAttributionsEndLine(rawLine) {
    return /^\s*\\end\{attributions\}\s*$/u.test(rawLine);
  }
  function parseAttributionsBlock(lines, startIndex) {
    const firstLine = getLineText(lines[startIndex]);
    const lineNumber = startIndex + 1;
    let options = { valign: "top", gap: 0, top: 0, bottom: 0 };
    let cursorIndex = startIndex + 1;
    if (/^\s*\\begin\{attributions\}\s*\[/u.test(firstLine)) {
      const bracketInput = [...lines];
      bracketInput[startIndex] = {
        ...lines[startIndex],
        text: firstLine.replace(/^\s*\\begin\{attributions\}\s*\[/u, "\\attributions[")
      };
      const optBlock = readTopLevelBracketBlock(bracketInput, startIndex, "attributions");
      options = parseAttributionsOptions(optBlock.content, lineNumber);
      cursorIndex = optBlock.endIndex + 1;
    } else if (!/^\s*\\begin\{attributions\}\s*$/u.test(firstLine)) {
      throw createSyntaxError("Invalid \\begin{attributions} syntax.", lineNumber);
    }
    const entries = [];
    let endIndex = -1;
    for (let i = cursorIndex; i < lines.length; i++) {
      const lineText = getLineText(lines[i]);
      if (!lineText.trim()) continue;
      if (isAttributionsEndLine(lineText)) {
        endIndex = i;
        break;
      }
      if (!/^\s*\\entry\s*\[/u.test(lineText)) {
        throw createSyntaxError("Only \\entry[...] commands are allowed inside \\begin{attributions}.", i + 1);
      }
      const block = readTopLevelBracketBlock(lines, i, "entry");
      const parsedEntry = parseAttributionEntry(block.content, i + 1);
      entries.push({
        parts: parsedEntry.parts,
        partUnits: parsedEntry.partUnits,
        lineNumber: i + 1,
        origin: lines[i]?.origin ?? null
      });
      i = block.endIndex;
    }
    if (endIndex < 0) {
      throw createSyntaxError("Missing \\end{attributions}.", lineNumber);
    }
    if (!entries.length) {
      throw createSyntaxError("\\begin{attributions} requires at least one \\entry[...].", lineNumber);
    }
    return {
      node: {
        type: "Attributions",
        options,
        entries,
        lineNumber,
        ...lines[startIndex]?.origin ? { source: lines[startIndex].origin } : {}
      },
      endIndex
    };
  }

  // engine/language/titlepage_parser.js
  var TITLEPAGE_COLUMN_SCHEMA = {
    valign: enumField(["top", "center", "bottom"]),
    top: numberField(),
    bottom: numberField(),
    font: dottedIdentField(),
    size: {
      apply(value, out, lineNumber) {
        const kw = value.match(/^\.(normal|small)$/u);
        if (kw) {
          out.size = kw[1] === "normal" ? 1 : 0.82;
          out.pointSizePt = null;
          return;
        }
        out.size = 1;
        out.pointSizePt = parseLengthValue(value, lineNumber, "size", { positive: true });
      }
    },
    step: numberField({ signed: true, min: -0.5 }),
    spacing: enumField(["em", "bounds", "metrics"])
  };
  function parseTitlePageColumnDirectives(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, TITLEPAGE_COLUMN_SCHEMA, lineNumber, "titlepage column", {
      allowEmpty: true,
      initial: createTitlePageColumnDirectives
    });
  }
  function parseTitlePageDividers(value, columnCount, lineNumber) {
    const trimmedValue = value.trim();
    if (trimmedValue === ".all") {
      return Array.from({ length: Math.max(columnCount - 1, 0) }, () => true);
    }
    if (trimmedValue === ".none") {
      return Array.from({ length: Math.max(columnCount - 1, 0) }, () => false);
    }
    const bracketMatch = trimmedValue.match(/^\[\s*([\s\S]*?)\s*\]$/u);
    if (!bracketMatch) {
      throw createSyntaxError('"dividers" must be .all, .none, or a bracketed list of divider indexes, e.g. dividers: [1, 2].', lineNumber);
    }
    const dividerIndexes = bracketMatch[1].split(",").map((entry) => entry.trim()).filter(Boolean);
    if (!dividerIndexes.length) {
      throw createSyntaxError('"dividers" must be .all, .none, or a bracketed list of divider indexes, e.g. dividers: [1, 2].', lineNumber);
    }
    const dividers = Array.from({ length: Math.max(columnCount - 1, 0) }, () => false);
    for (const entry of dividerIndexes) {
      if (!/^\d+$/u.test(entry)) {
        throw createSyntaxError(`Invalid divider index "${entry}".`, lineNumber);
      }
      const dividerIndex = Number(entry);
      if (dividerIndex < 1 || dividerIndex > columnCount - 1) {
        throw createSyntaxError(`Divider index "${entry}" is out of range for ${columnCount} titlepage columns.`, lineNumber);
      }
      dividers[dividerIndex - 1] = true;
    }
    return dividers;
  }
  var TITLEPAGE_SETUP_SCHEMA = {
    font: dottedIdentField(),
    ratios: {
      parse(value, lineNumber) {
        const m = value.match(/^\[\s*([\s\S]*?)\s*\]$/u);
        if (!m || !/^(?:\d+(?:\.\d+)?|\.\d+)(?:\s*,\s*(?:\d+(?:\.\d+)?|\.\d+)){0,3}$/u.test(m[1])) {
          throw createSyntaxError('"ratios" must be a bracketed list of 1 to 4 positive numbers, e.g. ratios: [1, 2.5, 1].', lineNumber);
        }
        const ratios = m[1].split(",").map((v) => parseNonNegativeNumberValue(v.trim(), lineNumber, "ratios"));
        if (ratios.some((v) => v <= 0) || ratios.length < 1 || ratios.length > 4) {
          throw createSyntaxError('"ratios" must define between 1 and 4 positive ratios.', lineNumber);
        }
        return ratios;
      }
    },
    dividers: { parse: (value) => value },
    topbox: blockField((content, ln) => parseTopBoxOptions(content, ln), { target: "topBoxOptions" })
  };
  function parseTitlePageDirectives(sourceText, lineNumber) {
    const seenCols = /* @__PURE__ */ new Set();
    const indexedBlocks = [
      {
        pattern: /^col\s*\[([1-4](?:\s*,\s*[1-4])*)\]\s*\[(.*)\]$/su,
        seenKey: (m) => `col:${m[1]}:${seenCols.size}`,
        label: (m) => `col[${m[1]}]`,
        apply(m, out, ln) {
          const parsedCol = parseTitlePageColumnDirectives(m[2], ln);
          for (const rawIndex of m[1].split(",")) {
            const colIndex = Number(rawIndex.trim()) - 1;
            if (seenCols.has(colIndex)) {
              throw createSyntaxError(`Duplicate "col[${colIndex + 1}]" directive in \\setup[titlepage].`, ln);
            }
            seenCols.add(colIndex);
            out.columnDirectives[colIndex] = { ...parsedCol };
          }
        }
      }
    ];
    const parsed = parseDirectiveBlock(sourceText, TITLEPAGE_SETUP_SCHEMA, lineNumber, "\\setup[titlepage]", {
      indexedBlocks,
      initial: () => ({ ratios: null, dividers: null, columnDirectives: [], topBoxOptions: null })
    });
    if (!parsed.ratios) {
      throw createSyntaxError('\\setup[titlepage] requires a "ratios:" directive.', lineNumber);
    }
    if (parsed.columnDirectives.length > parsed.ratios.length) {
      throw createSyntaxError("Titlepage column directives may not exceed the number of titlepage columns.", lineNumber);
    }
    let topBoxOptions = parsed.topBoxOptions;
    if (parsed.font != null) {
      topBoxOptions ??= parseTopBoxOptions("", lineNumber);
      topBoxOptions.font ??= parsed.font;
      for (let index = 0; index < parsed.ratios.length; index++) {
        parsed.columnDirectives[index] ??= {};
        parsed.columnDirectives[index].font ??= parsed.font;
      }
    }
    return {
      ratios: parsed.ratios,
      topBoxOptions,
      ...parsed.dividers !== null ? { dividersOverride: true } : {},
      dividers: parsed.dividers === null ? Array.from({ length: Math.max(parsed.ratios.length - 1, 0) }, () => true) : parseTitlePageDividers(parsed.dividers, parsed.ratios.length, lineNumber),
      columns: Array.from({ length: parsed.ratios.length }, (_value, index) => createTitlePageColumnDirectives(parsed.columnDirectives[index] ?? {}))
    };
  }
  function isTitlePageBeginLine(rawLine) {
    return /^\s*\\begin\{titlepage\}(?:\s*$|\s*\[)/u.test(rawLine);
  }
  function isTitlePageEndLine(rawLine) {
    return /^\s*\\end\{titlepage\}\s*$/u.test(rawLine);
  }
  function parseTitlePageSetupBlock(lines, startIndex) {
    const block = readTopLevelBracketBlock(lines, startIndex, "titlepagesetup");
    return {
      setup: parseTitlePageDirectives(block.content, startIndex + 1),
      endIndex: block.endIndex
    };
  }
  function parseTitlePageColumnContent(sourceText, metadata, lineNumber) {
    const resolvedSource = normalizeCommandWhitespace(resolveMetadataReferences(sourceText, metadata, lineNumber)).trim();
    if (!resolvedSource) {
      return null;
    }
    return parseTextParagraph(resolvedSource, DEFAULT_LAYOUT_DIRECTIVES, lineNumber, 0);
  }
  var TOPBOX_SCHEMA = {
    padding: lengthField(),
    bottommargin: lengthField(),
    font: TITLEPAGE_COLUMN_SCHEMA.font,
    size: TITLEPAGE_COLUMN_SCHEMA.size,
    step: TITLEPAGE_COLUMN_SCHEMA.step,
    spacing: TITLEPAGE_COLUMN_SCHEMA.spacing
  };
  function parseTopBoxOptions(sourceText, lineNumber) {
    return parseDirectiveBlock(sourceText, TOPBOX_SCHEMA, lineNumber, "topbox", {
      allowEmpty: true,
      initial: () => ({ ...createTitlePageColumnDirectives(), bottommargin: 12, padding: 8 })
    });
  }
  function parseTopBox(command, metadata, lineNumber, setupOptions) {
    if (command.optionalValue != null) throw createSyntaxError("Put topbox settings in \\setup[titlepage][topbox[...];].", lineNumber);
    const options = setupOptions ?? parseTopBoxOptions("", lineNumber);
    const source = resolveMetadataReferences(command.value, metadata, lineNumber).trim();
    if (!source || /[\\{}\n\r]/u.test(source.replace(/\\[\\%{}\[\];:]/gu, ""))) {
      throw createSyntaxError("Topbox requires one nonempty line of text (metadata references are allowed).", lineNumber);
    }
    return { ...options, text: decodeEscapes(source), lineNumber };
  }
  function parseTitlePageBlock(lines, startIndex, metadata, setup) {
    if (!/^\s*\\begin\{titlepage\}\s*$/u.test(lines[startIndex].text)) {
      throw createSyntaxError("Put title-page settings in \\setup[titlepage][...] before the document body.", startIndex + 1);
    }
    if (!setup) throw createSyntaxError("Titlepage requires a preamble \\setup[titlepage][...] block.", startIndex + 1);
    const sourceLines = lines.slice(startIndex, startIndex + 1).map((entry) => getLineText(entry));
    const columns = Array.from({ length: setup.ratios.length }, () => null);
    let cursor = startIndex + 1;
    let endLineNumber = null;
    let topBox = null;
    while (cursor < lines.length) {
      const line = lines[cursor];
      const rawLine = line.text;
      const trimmedLine = rawLine.trim();
      if (line.commentOnly) {
        sourceLines.push(rawLine);
        cursor += 1;
        continue;
      }
      if (isTitlePageEndLine(rawLine)) {
        sourceLines.push(rawLine);
        endLineNumber = cursor + 1;
        break;
      }
      if (!trimmedLine) {
        sourceLines.push(rawLine);
        cursor += 1;
        continue;
      }
      if (/^\s*\\topbox\b/u.test(rawLine)) {
        if (topBox) throw createSyntaxError("Only one topbox is allowed per titlepage.", cursor + 1);
        if (columns.some(Boolean)) throw createSyntaxError("Topbox must appear before titlepage columns.", cursor + 1);
        const command = readCommandWithOptionalBracketAndBraceArgument(lines, cursor, "topbox");
        topBox = parseTopBox(command, metadata, cursor + 1, setup.topBoxOptions);
        for (let index = cursor; index <= command.endIndex; index += 1) sourceLines.push(getLineText(lines[index]));
        cursor = command.endIndex + 1;
        continue;
      }
      if (!/^\s*\\col\b/u.test(rawLine)) {
        throw createSyntaxError("Only \\topbox{...} and \\col[n]{...} entries are allowed inside \\begin{titlepage}.", cursor + 1);
      }
      const columnCommand = readCommandWithOptionalBracketAndBraceArgument(lines, cursor, "col");
      for (let index = cursor; index <= columnCommand.endIndex; index += 1) {
        sourceLines.push(getLineText(lines[index]));
      }
      const columnValue = columnCommand.optionalValue?.trim() ?? "";
      if (!/^\d+$/u.test(columnValue)) {
        throw createSyntaxError("\\col index must be a positive integer.", cursor + 1);
      }
      const columnIndex = Number(columnValue);
      if (columnIndex < 1 || columnIndex > setup.ratios.length) {
        throw createSyntaxError(`\\col index ${columnIndex} is out of range for this titlepage.`, cursor + 1);
      }
      if (columns[columnIndex - 1]) {
        throw createSyntaxError(`Duplicate \\col[${columnIndex}] in titlepage.`, cursor + 1);
      }
      columns[columnIndex - 1] = {
        index: columnIndex,
        source: columnCommand.value,
        lineNumber: cursor + 1,
        directives: setup.columns[columnIndex - 1],
        paragraph: parseTitlePageColumnContent(columnCommand.value, metadata, cursor + 1)
      };
      cursor = columnCommand.endIndex + 1;
    }
    if (endLineNumber === null) {
      throw createSyntaxError("Missing \\end{titlepage}.", startIndex + 1);
    }
    return {
      node: createTitlePageNode({
        topBox,
        setup,
        columns,
        startLine: startIndex + 1,
        endLine: endLineNumber,
        sourceLines
      }),
      endIndex: endLineNumber - 1
    };
  }
  function isTitlePageSetupLine(rawLine) {
    return /^\s*\\titlepagesetup\[/u.test(rawLine);
  }

  // engine/language/parser.js
  function expandLastColumnParagraph(paragraph, maxPushUp = DEFAULT_GRID_CONFIG.reserveRows) {
    if (paragraph.type !== "Paragraph") {
      return [paragraph];
    }
    const breakIndexes = [];
    paragraph.tokens.forEach((token, index) => {
      if (token.type === TOKEN_TYPES.LASTCOL || token.type === TOKEN_TYPES.NEWLINE && typeof token.pushup === "number") {
        breakIndexes.push(index);
      }
    });
    if (!breakIndexes.length) {
      return [paragraph];
    }
    const nodes = [];
    let tokenStart = 0;
    let currentPushUp = paragraph.pushUp;
    let forceLastColumn = false;
    for (const breakIndex of breakIndexes) {
      const breakToken = paragraph.tokens[breakIndex];
      const slice = paragraph.tokens.slice(tokenStart, breakIndex);
      if (slice.length) {
        nodes.push(createParagraphNode({
          pushUp: currentPushUp,
          tokens: slice,
          source: paragraph.source,
          lineNumber: paragraph.lineNumber,
          directives: paragraph.directives,
          forceLastColumn
        }));
      }
      if (breakToken.type === TOKEN_TYPES.LASTCOL) {
        nodes.push(createFlowBreakNode("lastcol", "\\lastcol", paragraph.lineNumber));
        currentPushUp = 0;
        forceLastColumn = true;
      } else {
        if (breakToken.pushup > maxPushUp) {
          throw createSyntaxError(`\\tai value must be between 0 and ${maxPushUp}.`, paragraph.lineNumber);
        }
        currentPushUp = breakToken.pushup;
        forceLastColumn = false;
      }
      tokenStart = breakIndex + 1;
    }
    const trailingTokens = paragraph.tokens.slice(tokenStart);
    if (!trailingTokens.length) {
      throw createSyntaxError("\\lastcol or \\tai must be followed by renderable content.", paragraph.lineNumber);
    }
    nodes.push(createParagraphNode({
      pushUp: currentPushUp,
      tokens: trailingTokens,
      source: paragraph.source,
      lineNumber: paragraph.lineNumber,
      directives: paragraph.directives,
      forceLastColumn
    }));
    return nodes;
  }
  function isStandalonePageBreakLine(rawLine) {
    return /^\s*\\newpage\s*$/u.test(rawLine);
  }
  function isStandaloneNewFolioLine(rawLine) {
    return /^\s*\\newfolio\s*$/u.test(rawLine);
  }
  function startsJuanCommand(rawLine) {
    return /^\s*\\juan(?:\s|\[|\{)/u.test(rawLine);
  }
  function parseImageCommand(lines, index) {
    const command = readCommandWithOptionalBracketAndBraceArgument(lines, index, "image");
    const entries = splitTopLevelStatements(command.optionalValue ?? "");
    if (entries.length !== 1 || !/^cols\s*:\s*\d+$/u.test(entries[0])) {
      throw createSyntaxError("Use \\image[cols:n;]{path.svg} with exactly one cols setting.", index + 1);
    }
    const cols = Number(entries[0].split(":")[1].trim());
    if (!Number.isSafeInteger(cols) || cols < 1) throw createSyntaxError("Image cols must be a positive integer.", index + 1);
    const path2 = command.value.trim();
    if (!path2) throw createSyntaxError("Image path may not be empty.", index + 1);
    return { node: { type: "Image", cols, path: path2, lineNumber: index + 1, source: command.source }, endIndex: command.endIndex };
  }
  function parseHeadingOptions(source, commandName, lineNumber) {
    const result = {};
    if (source == null) return result;
    const entries = splitTopLevelStatements(source);
    if (!entries.length) throw createSyntaxError(`\\${commandName} options may not be empty.`, lineNumber);
    for (const entry of entries) {
      const option = entry.match(/^(short|layout)\s*:\s*(.+)$/su);
      if (!option) throw createSyntaxError(`Use \\${commandName}[short:{...};]{heading}; heading options are short and juan-only layout.`, lineNumber);
      const [, key, value] = option;
      if (Object.hasOwn(result, key)) throw createSyntaxError(`Duplicate "${key}" option in \\${commandName}.`, lineNumber);
      if (key === "short") {
        result.short = parseRequiredBracedValue(value, lineNumber, "Heading short name").trim();
        if (!result.short) throw createSyntaxError("Heading short name may not be empty.", lineNumber);
      } else {
        if (commandName !== "juan") throw createSyntaxError("Only \\juan supports a layout option.", lineNumber);
        const reference = value.match(/^\.([\p{L}_][\p{L}\p{N}_-]*)$/u);
        if (!reference) throw createSyntaxError("Juan layout requires layout:.name.", lineNumber);
        result.layout = reference[1];
      }
    }
    return result;
  }
  function parseJuanBlock(lines, startIndex, lineNumber = startIndex + 1) {
    const command = readCommandWithOptionalBracketAndBraceArgument(lines, startIndex, "juan");
    const options = parseHeadingOptions(command.optionalValue, "juan", lineNumber);
    const fullName = command.value.trim();
    const layoutName = options.layout ?? null;
    const abbreviation = options.short ?? fullName;
    if (!fullName) {
      throw createSyntaxError("\\juan requires non-empty braced content.", lineNumber);
    }
    if (!abbreviation) {
      throw createSyntaxError("\\juan abbreviation may not be empty.", lineNumber);
    }
    const headingTokens = parseInlineText(fullName, lineNumber);
    if (!headingTokens.length) {
      throw createSyntaxError("\\juan heading has no renderable content.", lineNumber);
    }
    return {
      node: { ...layoutName ? { layoutName } : {}, ...createJuanNode({
        abbreviation,
        fullName,
        headingParagraph: {
          ...createParagraphNode({
            pushUp: 0,
            tokens: headingTokens,
            source: fullName,
            lineNumber,
            directives: DEFAULT_LAYOUT_DIRECTIVES
          }),
          headingLevel: 1,
          headingTitle: fullName,
          outlineAnchor: true
        },
        source: command.source,
        lineNumber
      }) },
      endIndex: command.endIndex
    };
  }
  var PARAGRAPH_PARSE_CACHE = /* @__PURE__ */ new Map();
  var PARAGRAPH_PARSE_CACHE_MAX = 500;
  var INLINE_CONTEXT_KEY_CACHE = /* @__PURE__ */ new WeakMap();
  var STATEFUL_INLINE_RE = /\\(?:meta|meipi|sidetext|sidenote)\b/u;
  function getInlineContextCacheKey(context) {
    let key = INLINE_CONTEXT_KEY_CACHE.get(context);
    if (key === void 0) {
      key = JSON.stringify(context);
      INLINE_CONTEXT_KEY_CACHE.set(context, key);
    }
    return key;
  }
  function parseParagraphBlock(blockLines, directives, lineNumber, maxPushUp = DEFAULT_GRID_CONFIG.reserveRows, context = createInlineParseContext()) {
    const source = blockLines.join("\n");
    if (isStandalonePageBreakLine(source)) {
      return createFlowBreakNode("page", source, lineNumber);
    }
    if (isStandaloneNewFolioLine(source)) {
      return createFlowBreakNode("folio", source, lineNumber);
    }
    if (startsJuanCommand(source)) {
      const parsedJuan = parseJuanBlock(blockLines.map((text) => ({ text })), 0, lineNumber);
      return parsedJuan.node;
    }
    if (!STATEFUL_INLINE_RE.test(source)) {
      const cacheKey = `${maxPushUp}|${getInlineContextCacheKey(context)}|${source}`;
      const cached = PARAGRAPH_PARSE_CACHE.get(cacheKey);
      if (cached) {
        return createParagraphNode({
          pushUp: cached.pushUp,
          tokens: cached.tokens,
          source,
          lineNumber,
          directives
        });
      }
      const parsed = parseTextParagraph(source, directives, lineNumber, maxPushUp, context);
      if (PARAGRAPH_PARSE_CACHE.size >= PARAGRAPH_PARSE_CACHE_MAX) {
        const oldest = PARAGRAPH_PARSE_CACHE.keys().next().value;
        if (oldest !== void 0) PARAGRAPH_PARSE_CACHE.delete(oldest);
      }
      PARAGRAPH_PARSE_CACHE.set(cacheKey, { pushUp: parsed.pushUp, tokens: parsed.tokens });
      return parsed;
    }
    return parseTextParagraph(source, directives, lineNumber, maxPushUp, context);
  }
  function countLineBraceDelta(line) {
    let delta = 0;
    for (let i = 0; i < line.length; i += 1) {
      const c = line.charCodeAt(i);
      if (c === 123) delta += 1;
      else if (c === 125) delta -= 1;
    }
    return delta;
  }
  function collectParagraphBlock(lines, startIndex, stopPredicate) {
    const firstText = lines[startIndex].text;
    const blockLines = [firstText];
    let scopeDepth = countLineBraceDelta(firstText);
    let cursor = startIndex + 1;
    while (cursor < lines.length) {
      const line = lines[cursor];
      const rawLine = line.text;
      if (line.commentOnly) {
        cursor += 1;
        continue;
      }
      if (!rawLine.trim()) {
        cursor += 1;
        break;
      }
      if (scopeDepth === 0 && stopPredicate(rawLine)) {
        break;
      }
      blockLines.push(rawLine);
      scopeDepth += countLineBraceDelta(rawLine);
      cursor += 1;
    }
    return {
      blockLines,
      nextIndex: cursor
    };
  }
  var SCOPE_FORBIDDEN_COMMANDS = Object.entries(commands_default).filter(([, spec]) => (spec.type === "preamble" || spec.type === "block" || spec.type === "environment") && !spec.allowedIn.includes("scope") && !spec.allowedIn.includes("titlepage")).map(([name]) => name);
  var SCOPE_FORBIDDEN_RE = new RegExp(`^\\s*\\\\(?:${SCOPE_FORBIDDEN_COMMANDS.join("|")})\\b`, "u");
  var JUANOPENING_FORBIDDEN_RE = new RegExp(`\\\\(?:${[...SCOPE_FORBIDDEN_COMMANDS, "setup"].join("|")})\\b`, "u");
  var BLOCK_BOUNDARY_RE = new RegExp(
    `^\\s*(?:[{}]\\s*$|\\\\(?:${Object.entries(commands_default).filter(([, spec]) => spec.type === "preamble" || spec.type === "block" || spec.type === "environment").map(([name]) => name).join("|")})(?=\\s|\\{|\\[|$))`,
    "u"
  );
  function parseTextDocument(sourceText, inherited = null, { fragment = false, formatting = null, inGroup = false, sourceMap = null, reserveRows = DEFAULT_GRID_CONFIG.reserveRows } = {}) {
    const lines = normalizeTextDocumentLines(sourceText);
    const children = [];
    const segments = [];
    let geometry = inheritSettings(createGeometry(), inherited?.geometry);
    let fontSetup = inherited?.fontSetup ? structuredClone(inherited.fontSetup) : null;
    let substitutions = inherited?.substitutions ? structuredClone(inherited.substitutions) : null;
    let substitutionLines = {};
    const seenFonts = /* @__PURE__ */ new Set();
    const seenSubstitutions = /* @__PURE__ */ new Set();
    let fontDefaultOpticalCorrection = false;
    let sawFontDefaultOpticalCorrection = false;
    let metadata = inheritSettings(createMetadata(), inherited?.metadata);
    let banxinSetup = inherited?.banxinSetup ? structuredClone(inherited.banxinSetup) : null;
    let titlePageSetup = inherited?.titlePageSetup ? structuredClone(inherited.titlePageSetup) : null;
    let meipiSetup = inherited?.meipiSetup ? structuredClone(inherited.meipiSetup) : { ...DEFAULT_MEIPI_SETUP };
    const meipis = structuredClone(inherited?.meipis ?? {});
    const seenMeipis = /* @__PURE__ */ new Set();
    let sidetextSetup = inherited?.sidetextSetup ? structuredClone(inherited.sidetextSetup) : { ...DEFAULT_SIDETEXT_SETUP };
    const sidetexts = structuredClone(inherited?.sidetexts ?? {});
    const seenSidetexts = /* @__PURE__ */ new Set();
    let sidenoteSetup = inherited?.sidenoteSetup ? structuredClone(inherited.sidenoteSetup) : { ...DEFAULT_SIDENOTE_SETUP };
    const sidenotes = structuredClone(inherited?.sidenotes ?? {});
    const seenSidenotes = /* @__PURE__ */ new Set();
    let layoutSetup = inherited?.layoutSetup ? structuredClone(inherited.layoutSetup) : null;
    const layouts = structuredClone(inherited?.layouts ?? {});
    const headingDefaults = structuredClone(inherited?.headingDefaults ?? {});
    const headingStyles = structuredClone(inherited?.headingStyles ?? { section: {}, subsection: {} });
    const seenHeadings = /* @__PURE__ */ new Set();
    const profiles = structuredClone(inherited?.profiles ?? {}), banxinStyles = structuredClone(inherited?.banxinStyles ?? {}), fishtailStyles = structuredClone(inherited?.fishtailStyles ?? {}), parlayoutStyles = structuredClone(inherited?.parlayoutStyles ?? {});
    const seenProfiles = /* @__PURE__ */ new Set(), seenBanxinStyles = /* @__PURE__ */ new Set(), seenFishtailStyles = /* @__PURE__ */ new Set(), seenParlayoutStyles = /* @__PURE__ */ new Set();
    const seenLayouts = /* @__PURE__ */ new Set();
    let sawFontSetup = false, sawTitlePageSetup = false, sawMeipiSetup = false, sawSidetextSetup = false, sawSidenoteSetup = false;
    let activeReverseRows = layoutSetup?.grid?.reserveRows ?? reserveRows;
    let sawRenderableContent = false;
    let sawGeometry = false;
    let sawMetadata = false;
    let sawBanxinSetup = false;
    const hasDocumentWrapper = lines.some((line) => /^\s*\\begin\{document\}\s*$/u.test(line.text));
    let documentStarted = false;
    let documentEnded = false;
    let activePlacement = formatting?.placement ?? {};
    let activeText = formatting?.text ?? {};
    const textDeclarations = [];
    const scopeStack = [];
    let sawFormatting = false;
    let lastParagraphEnd = -1;
    let lastJuanEnd = -1;
    for (let index = 0; index < lines.length; index += 1) {
      const line = lines[index];
      let rawLine = line.text;
      let trimmedLine = rawLine.trim();
      if (line.commentOnly) {
        continue;
      }
      if (!trimmedLine) {
        continue;
      }
      if (trimmedLine.startsWith("{") && trimmedLine !== "{") {
        let scopeSource = "", argument = null, end = index;
        for (; end < lines.length; end++) {
          scopeSource += (end === index ? "" : "\n") + stripCommentFromLine(lines[end].originalText).text;
          argument = parseBraceArgument(scopeSource, scopeSource.indexOf("{"));
          if (argument) break;
        }
        if (argument && (/\\parlayout\s*\[/u.test(argument.value) || /\n\s*\n/u.test(argument.value))) {
          if (lastParagraphEnd === index - 1 && lines[index - 1]?.text.trim()) throw createSyntaxError("Block scopes must start between paragraphs.", index + 1);
          if (scopeSource.slice(argument.nextIndex).trim()) throw createSyntaxError("Block scopes must end between paragraphs.", end + 1);
          if (documentEnded || hasDocumentWrapper && !documentStarted) throw createSyntaxError("Formatting scopes belong in document content.", index + 1);
          let nested;
          try {
            nested = parseTextDocument(argument.value, { geometry, fontSetup, substitutions, metadata, banxinSetup, titlePageSetup, meipiSetup, meipis, sidetextSetup, sidetexts, sidenoteSetup, sidenotes, layoutSetup, layouts, parlayoutStyles }, { fragment: true, inGroup: true, reserveRows: activeReverseRows, formatting: { placement: activePlacement, text: activeText } });
          } catch (error) {
            throw createSyntaxError(error.message, index + (error.lineNumber ?? 1));
          }
          const adjusted = /* @__PURE__ */ new Set();
          for (const node of [...nested.children, ...nested.segments]) {
            if (!adjusted.has(node)) {
              if (node.lineNumber) node.lineNumber += index;
              adjusted.add(node);
            }
          }
          children.push(...nested.children);
          segments.push(...nested.segments);
          sawFormatting = true;
          sawRenderableContent ||= nested.contentKind === "renderable";
          index = end;
          continue;
        }
      }
      if (trimmedLine === "{") {
        if (documentEnded) throw createSyntaxError("Content after document end.", index + 1);
        if (hasDocumentWrapper && !documentStarted) throw createSyntaxError("Formatting scopes must follow document start.", index + 1);
        if (lastParagraphEnd === index - 1 && lines[index - 1]?.text.trim()) throw createSyntaxError("Block scopes must start between paragraphs.", index + 1);
        scopeStack.push({ placement: activePlacement, text: activeText, line: index + 1 });
        activePlacement = { ...activePlacement };
        sawFormatting = true;
        continue;
      }
      if (trimmedLine === "}") {
        const parent = scopeStack.pop();
        if (!parent) throw createSyntaxError("Unmatched closing brace in content scope.", index + 1);
        activePlacement = parent.placement;
        activeText = parent.text;
        continue;
      }
      if ((inGroup || scopeStack.length) && SCOPE_FORBIDDEN_RE.test(rawLine)) throw createSyntaxError("Structural commands and setup are not allowed inside formatting scopes.", index + 1);
      if (/^\s*\\text\[/u.test(rawLine)) {
        if (documentEnded || hasDocumentWrapper && !documentStarted) throw createSyntaxError("Formatting declarations belong in document content.", index + 1);
        const block = readTopLevelBracketBlock(lines, index, "text", true);
        const declaration = parseTextDirectives(block.content, index + 1);
        textDeclarations.push(declaration);
        activeText = inheritSettings(activeText, declaration);
        index = block.endIndex;
        sawFormatting = true;
        if (!block.trailingText) continue;
        rawLine = block.trailingText;
        trimmedLine = rawLine.trim();
        lines[index] = { ...lines[index], text: rawLine };
      }
      if (/^\s*\\parlayout\[/u.test(rawLine)) {
        if (lastParagraphEnd === index - 1 && lines[index - 1]?.text.trim()) throw createSyntaxError("Paragraph layout declarations must occur between paragraphs.", index + 1);
        if (documentEnded || hasDocumentWrapper && !documentStarted) throw createSyntaxError("Formatting declarations belong in document content.", index + 1);
        let block;
        try {
          block = readTopLevelBracketBlock(lines, index, "parlayout", true);
        } catch (error) {
          throw createSyntaxError("Use { \\parlayout[...] content } with no content argument. " + error.message, index + 1);
        }
        if (block.trailingText.startsWith("{")) throw createSyntaxError("Use { \\parlayout[...] content } with no content argument.", index + 1);
        activePlacement = parseParlayoutUsage(block.content, index + 1, { parlayoutStyles, activePlacement });
        index = block.endIndex;
        sawFormatting = true;
        if (!block.trailingText) continue;
        rawLine = block.trailingText;
        trimmedLine = rawLine.trim();
        lines[index] = { ...lines[index], text: rawLine };
      }
      if (/^\\begin\{document\}\s*$/u.test(trimmedLine)) {
        if (documentStarted || sawRenderableContent) throw createSyntaxError("Duplicate or misplaced document start.", index + 1);
        documentStarted = true;
        continue;
      }
      if (/^\\end\{document\}\s*$/u.test(trimmedLine)) {
        if (!documentStarted || documentEnded) throw createSyntaxError("Unexpected document end.", index + 1);
        documentEnded = true;
        continue;
      }
      if (documentEnded) throw createSyntaxError("Content after document end.", index + 1);
      const isPreamble = /^\s*\\layoutsetup\[/u.test(rawLine) || isFontSetupLine(rawLine) || isGeometryLine(rawLine) || isMetadataLine(rawLine) || isBanxinSetupLine(rawLine) || isTitlePageSetupLine(rawLine) || /^\s*\\(?:sectionsetup|subsectionsetup|profilesetup|parlayoutsetup|meipisetup|sidetextsetup|sidenotesetup)\[/u.test(rawLine);
      if (documentStarted && isPreamble) throw createSyntaxError("Setup blocks must precede document start.", index + 1);
      if (hasDocumentWrapper && !documentStarted && !isPreamble) {
        throw createSyntaxError("Content must follow document start.", index + 1);
      }
      if (/^\s*\\parlayoutsetup\[/u.test(rawLine)) {
        if (sawRenderableContent || sawFormatting) throw createSyntaxError("Setup must precede content.", index + 1);
        const block = readNamedSetup(lines, index, "parlayoutsetup");
        if (!block.name || block.name === "default" || seenParlayoutStyles.has(block.name)) {
          throw createSyntaxError("Parlayout presets require a unique name other than default.", index + 1);
        }
        seenParlayoutStyles.add(block.name);
        parlayoutStyles[block.name] = parseParlayoutDirectives(block.content, index + 1, "\\setup[parlayout][...]");
        index = block.endIndex;
        continue;
      }
      if (/^\s*\\profilesetup\[/u.test(rawLine)) {
        if (sawRenderableContent || sawFormatting) throw createSyntaxError("Setup must precede content.", index + 1);
        const block = readNamedSetup(lines, index, "profilesetup");
        if (!block.name || block.name === "default" || seenProfiles.has(block.name)) throw createSyntaxError("Profiles require a unique name other than default.", index + 1);
        const profile = {};
        const seenOverrides = /* @__PURE__ */ new Set();
        for (const entry of splitTopLevelStatements(block.content)) {
          const blockMatch = entry.match(/^(layout|section|subsection|banxin)\s*\[([\s\S]*)\]$/u);
          if (blockMatch) {
            const [, target, content] = blockMatch;
            if (seenOverrides.has(target)) throw createSyntaxError(`Duplicate "${target}" override in profile.`, index + 1);
            seenOverrides.add(target);
            if (target === "layout") profile.layoutOverrides = parseLayoutSetup(content, index + 1, true);
            else if (target === "banxin") profile.banxinOverrides = parseBanxinSetupDirectives(content, index + 1, true);
            else profile[`${target}Overrides`] = parseHeadingSetup(content, target, index + 1);
            continue;
          }
          const ref = entry.match(/^(layout|section|subsection|banxin)\s*:\s*\.([\p{L}_][\p{L}\p{N}_-]*)$/u);
          if (!ref || Object.hasOwn(profile, ref[1])) throw createSyntaxError("Invalid or duplicate profile reference.", index + 1);
          profile[ref[1]] = ref[2];
        }
        seenProfiles.add(block.name);
        profiles[block.name] = profile;
        index = block.endIndex;
        continue;
      }
      if (/^\s*\\useprofile\b/u.test(rawLine)) {
        if (!/^\s*\\useprofile\[/u.test(rawLine)) {
          throw createSyntaxError("Use \\useprofile[.name] instead of braced profile selection.", index + 1);
        }
        const command = readTopLevelBracketBlock(lines, index, "useprofile");
        const reference = command.content.trim();
        if (!/^\.[\p{L}_][\p{L}\p{N}_-]*$/u.test(reference)) {
          throw createSyntaxError("Use \\useprofile[.name] with one dotted profile reference.", index + 1);
        }
        const node = { type: "ProfileChange", name: reference.slice(1), lineNumber: index + 1 };
        children.push(node);
        segments.push(node);
        sawFormatting = true;
        index = command.endIndex;
        continue;
      }
      if (/^\s*\\sidetextsetup\[/u.test(rawLine)) {
        if (sawRenderableContent || sawFormatting) throw createSyntaxError("Setup must precede content.", index + 1);
        const block = readNamedSetup(lines, index, "sidetextsetup");
        const key = block.name ?? "";
        if (seenSidetexts.has(key)) {
          throw createSyntaxError(block.name ? `Duplicate sidetext setup "${block.name}".` : "Duplicate default sidetext setup.", index + 1);
        }
        seenSidetexts.add(key);
        const parsed = parseSidetextSetup(block.content, index + 1);
        if (block.name) sidetexts[block.name] = parsed;
        else {
          sidetextSetup = inheritSettings(sidetextSetup, parsed);
          sawSidetextSetup = true;
        }
        index = block.endIndex;
        continue;
      }
      if (/^\s*\\sidenotesetup\[/u.test(rawLine)) {
        if (sawRenderableContent || sawFormatting) throw createSyntaxError("Setup must precede content.", index + 1);
        const block = readNamedSetup(lines, index, "sidenotesetup");
        const key = block.name ?? "";
        if (seenSidenotes.has(key)) {
          throw createSyntaxError(block.name ? `Duplicate sidenote setup "${block.name}".` : "Duplicate default sidenote setup.", index + 1);
        }
        seenSidenotes.add(key);
        const parsed = parseSidenoteSetup(block.content, index + 1);
        if (block.name) sidenotes[block.name] = parsed;
        else {
          sidenoteSetup = inheritSettings(sidenoteSetup, parsed);
          sawSidenoteSetup = true;
        }
        index = block.endIndex;
        continue;
      }
      if (/^\s*\\meipisetup\[/u.test(rawLine)) {
        if (sawRenderableContent || sawFormatting) throw createSyntaxError("Setup must precede content.", index + 1);
        const block = readNamedSetup(lines, index, "meipisetup");
        const key = block.name ?? "";
        if (seenMeipis.has(key)) {
          throw createSyntaxError(block.name ? `Duplicate meipi setup "${block.name}".` : "Duplicate default meipi setup.", index + 1);
        }
        seenMeipis.add(key);
        const parsed = parseMeipiSetup(block.content, index + 1);
        if (block.name) meipis[block.name] = parsed;
        else {
          meipiSetup = inheritSettings(meipiSetup, parsed);
          sawMeipiSetup = true;
        }
        index = block.endIndex;
        continue;
      }
      const headingSetup = rawLine.match(/^\s*\\(sectionsetup|subsectionsetup)\[/u);
      if (headingSetup) {
        if (sawRenderableContent || sawFormatting) throw createSyntaxError("Setup must precede content.", index + 1);
        const kind = headingSetup[1] === "sectionsetup" ? "section" : "subsection";
        const block = readNamedSetup(lines, index, headingSetup[1]);
        const key = kind + ":" + (block.name ?? "");
        if (seenHeadings.has(key)) throw createSyntaxError("Duplicate heading setup.", index + 1);
        seenHeadings.add(key);
        const parsed = parseHeadingSetup(block.content, index + 1, kind);
        if (block.name) headingStyles[kind][block.name] = parsed;
        else headingDefaults[kind] = inheritSettings(headingDefaults[kind], parsed);
        index = block.endIndex;
        continue;
      }
      if (/^\s*\\begin\{juanopening\}\s*$/u.test(rawLine)) {
        const juan = segments.at(-1);
        if (juan?.type !== "Juan" || juan.openingSource != null || lines.slice(lastJuanEnd + 1, index).some((l) => l.text.trim())) throw createSyntaxError("juanopening must immediately follow a juan and occur once.", index + 1);
        let end = index + 1;
        for (; end < lines.length && !/^\s*\\end\{juanopening\}\s*$/u.test(lines[end].text); end++) ;
        if (end === lines.length) throw createSyntaxError("Missing end of juanopening.", index + 1);
        const source = lines.slice(index + 1, end).map((l) => stripCommentFromLine(l.originalText).text).join("\n");
        if (JUANOPENING_FORBIDDEN_RE.test(maskEscapes(source))) throw createSyntaxError("juanopening may contain scoped content only.", index + 1);
        const parsed = parseTextCommandFragment(mapMetadataReferences(source, () => "\u6587", index + 1), { geometry, fontSetup, substitutions, metadata, banxinSetup, titlePageSetup, meipiSetup, meipis, sidetextSetup, sidetexts, sidenoteSetup, sidenotes, layoutSetup, layouts, parlayoutStyles });
        if (parsed.contentKind !== "renderable") throw createSyntaxError("juanopening requires content.", index + 1);
        juan.openingSource = source;
        juan.openingLine = index + 2;
        index = end;
        continue;
      }
      if (isAttributionsBeginLine(rawLine)) {
        const parsed = parseAttributionsBlock(lines, index);
        children.push(parsed.node);
        segments.push(parsed.node);
        sawRenderableContent = true;
        index = parsed.endIndex;
        continue;
      }
      if (/^\s*\\image\b/u.test(rawLine)) {
        const parsed = parseImageCommand(lines, index);
        children.push(parsed.node);
        segments.push(parsed.node);
        sawRenderableContent = true;
        index = parsed.endIndex;
        continue;
      }
      const hierarchy = rawLine.match(/^\s*\\(section|subsection)(?=\s|\{|\[)/u);
      if (hierarchy) {
        const command = readCommandWithOptionalBracketAndBraceArgument(lines, index, hierarchy[1]);
        const options = parseHeadingOptions(command.optionalValue, hierarchy[1], index + 1);
        const fullName = command.value.trim(), abbreviation = options.short ?? fullName;
        if (!fullName || !abbreviation) throw createSyntaxError("Hierarchy names may not be empty.", index + 1);
        const node = { type: hierarchy[1] === "section" ? "Section" : "Subsection", fullName, abbreviation, lineNumber: index + 1, source: command.source };
        children.push(node);
        segments.push(node);
        sawRenderableContent = true;
        index = command.endIndex;
        continue;
      }
      if (/^\s*\\layoutsetup\[/u.test(rawLine)) {
        if (sawRenderableContent) throw createSyntaxError("\\setup[layout] must precede content.", index + 1);
        const block = readLayoutSetup(lines, index), key = block.name ?? "";
        if (seenLayouts.has(key)) throw createSyntaxError("Duplicate \\setup[layout] name.", index + 1);
        seenLayouts.add(key);
        const setup = parseLayoutSetup(block.content, index + 1, Boolean(block.name));
        if (block.name) Object.defineProperty(layouts, block.name, { value: inheritSettings(layouts[block.name], setup), enumerable: true, configurable: true, writable: true });
        else layoutSetup = inheritSettings(layoutSetup, setup);
        activeReverseRows = layoutSetup.grid?.reserveRows ?? 0;
        index = block.endIndex;
        continue;
      }
      if (isFontSetupLine(rawLine)) {
        if (sawRenderableContent) throw createSyntaxError("\\setup[font] must precede content.", index + 1);
        const block = readNamedSetup(lines, index, "fontsetup");
        if (block.name) {
          if (seenFonts.has(block.name)) {
            throw createSyntaxError(`Duplicate font "${block.name}".`, index + 1);
          }
          seenFonts.add(block.name);
          const parsedFont = parseNamedFontSetup(block.name, block.content, index + 1, fontDefaultOpticalCorrection);
          fontSetup ??= {};
          Object.defineProperty(fontSetup, block.name, { value: parsedFont, enumerable: true, configurable: true, writable: true });
        } else {
          const globalFont = parseFontGlobalSetup(block.content, index + 1);
          if (globalFont.opticalCorrection !== null) {
            if (sawFontDefaultOpticalCorrection) {
              throw createSyntaxError("Duplicate global opticalcorrection in \\setup[font].", index + 1);
            }
            sawFontDefaultOpticalCorrection = true;
            fontDefaultOpticalCorrection = globalFont.opticalCorrection;
            if (fontSetup) {
              for (const def of Object.values(fontSetup)) {
                if (!def.explicitOpticalCorrection) def.opticalCorrection = fontDefaultOpticalCorrection;
              }
            }
          }
          if (globalFont.substitutions) {
            substitutions ??= {};
            for (const [src, dst] of Object.entries(globalFont.substitutions)) {
              if (seenSubstitutions.has(src)) {
                throw createSyntaxError(`Duplicate substitution for "${src}".`, globalFont.substitutionLines?.[src] ?? index + 1);
              }
              seenSubstitutions.add(src);
              Object.defineProperty(substitutions, src, { value: dst, enumerable: true, configurable: true, writable: true });
              if (globalFont.substitutionLines?.[src]) substitutionLines[src] = globalFont.substitutionLines[src];
            }
          }
        }
        sawFontSetup = true;
        index = block.endIndex;
        continue;
      }
      if (isGeometryLine(rawLine)) {
        if (sawRenderableContent) {
          throw createSyntaxError("\\setup[geometry] must appear before all paragraph content.", index + 1);
        }
        if (sawGeometry) {
          throw createSyntaxError("Only one \\setup[geometry] block is allowed.", index + 1);
        }
        const parsedGeometry = parseGeometryBlock(lines, index);
        geometry = inheritSettings(geometry, parsedGeometry.geometry);
        activeReverseRows = layoutSetup?.grid?.reserveRows ?? reserveRows;
        sawGeometry = true;
        index = parsedGeometry.endIndex;
        continue;
      }
      if (isMetadataLine(rawLine)) {
        if (sawRenderableContent) {
          throw createSyntaxError("\\setup[metadata] must appear before all paragraph content.", index + 1);
        }
        if (sawMetadata) {
          throw createSyntaxError("Only one \\setup[metadata] block is allowed.", index + 1);
        }
        const parsedMetadata = parseMetadataBlock(lines, index);
        metadata = { ...metadata, ...parsedMetadata.metadata };
        sawMetadata = true;
        index = parsedMetadata.endIndex;
        continue;
      }
      if (isFishtailSetupLine(rawLine)) {
        if (sawRenderableContent) {
          throw createSyntaxError("\\setup[fishtail] must appear before all paragraph content.", index + 1);
        }
        const named = readNamedSetup(lines, index, "fishtailsetup");
        if (named.name) {
          if (named.name === "none" || seenFishtailStyles.has(named.name)) {
            throw createSyntaxError(`Duplicate or reserved fishtail definition "${named.name}".`, index + 1);
          }
          seenFishtailStyles.add(named.name);
          fishtailStyles[named.name] = parseFishtailSpecDirectives(named.content, index + 1);
          index = named.endIndex;
          continue;
        }
        const parsedMap = parseFishtailSetupDirectives(named.content, index + 1);
        for (const [ftName, ftSpec] of Object.entries(parsedMap)) {
          if (seenFishtailStyles.has(ftName)) {
            throw createSyntaxError(`Duplicate fishtail definition "${ftName}".`, index + 1);
          }
          seenFishtailStyles.add(ftName);
          fishtailStyles[ftName] = ftSpec;
        }
        index = named.endIndex;
        continue;
      }
      if (isBanxinSetupLine(rawLine)) {
        const named = readNamedSetup(lines, index, "banxinsetup");
        if (named.name) {
          if (sawRenderableContent || sawFormatting || seenBanxinStyles.has(named.name)) throw createSyntaxError("Duplicate or misplaced named banxin setup.", index + 1);
          seenBanxinStyles.add(named.name);
          banxinStyles[named.name] = parseBanxinSetupDirectives(named.content, index + 1, true);
          index = named.endIndex;
          continue;
        }
        if (sawRenderableContent) {
          throw createSyntaxError("\\setup[banxin] must appear before all paragraph content.", index + 1);
        }
        if (sawBanxinSetup) {
          throw createSyntaxError("Only one \\setup[banxin] block is allowed.", index + 1);
        }
        const parsedBanxinSetup = parseBanxinSetupBlock(lines, index);
        banxinSetup = parsedBanxinSetup.banxinSetup;
        sawBanxinSetup = true;
        index = parsedBanxinSetup.endIndex;
        continue;
      }
      if (isTitlePageSetupLine(rawLine)) {
        if (sawRenderableContent) throw createSyntaxError("Title-page setup must precede all content.", index + 1);
        if (sawTitlePageSetup) throw createSyntaxError("Only one \\setup[titlepage] block is allowed.", index + 1);
        sawTitlePageSetup = true;
        const parsedSetup = parseTitlePageSetupBlock(lines, index);
        titlePageSetup = parsedSetup.setup;
        index = parsedSetup.endIndex;
        continue;
      }
      if (isTitlePageEndLine(rawLine)) {
        throw createSyntaxError("Unexpected \\end{titlepage}.", index + 1);
      }
      if (isStandalonePageBreakLine(rawLine) || isStandaloneNewFolioLine(rawLine)) {
        const flowBreak = createFlowBreakNode(isStandaloneNewFolioLine(rawLine) ? "folio" : "page", rawLine, index + 1);
        children.push(flowBreak);
        segments.push(flowBreak);
        sawRenderableContent = true;
        continue;
      }
      if (startsJuanCommand(rawLine)) {
        const parsedJuan = parseJuanBlock(lines, index, index + 1);
        lastJuanEnd = parsedJuan.endIndex;
        for (const token of parsedJuan.node.headingParagraph.tokens) {
          const style = inheritSettings(activeText, token.textStyle);
          if (Object.keys(style).length) token.textStyle = style;
        }
        if (!fragment && parsedJuan.node.layoutName && !Object.hasOwn(layouts, parsedJuan.node.layoutName)) throw createSyntaxError(`Unknown layout "${parsedJuan.node.layoutName}".`, index + 1);
        activeReverseRows = layoutSetup ? inheritSettings(layoutSetup, layouts[parsedJuan.node.layoutName]).grid?.reserveRows ?? 0 : reserveRows;
        children.push(parsedJuan.node);
        segments.push(parsedJuan.node);
        sawRenderableContent = true;
        index = parsedJuan.endIndex;
        continue;
      }
      if (isTitlePageBeginLine(rawLine)) {
        const parsedTitlePage = parseTitlePageBlock(lines, index, metadata, titlePageSetup);
        for (const column of parsedTitlePage.node.columns.filter(Boolean)) {
          for (const token of column.paragraph.tokens) {
            const style = inheritSettings(activeText, token.textStyle);
            if (Object.keys(style).length) token.textStyle = style;
          }
        }
        if (parsedTitlePage.node.topBox) {
          const normal = activeText.full?.normal;
          if (normal?.font) parsedTitlePage.node.topBox.font = normal.font;
          if (normal?.size) parsedTitlePage.node.topBox.pointSizePt = normal.size;
        }
        children.push(parsedTitlePage.node);
        segments.push(parsedTitlePage.node);
        sawRenderableContent = true;
        index = parsedTitlePage.endIndex;
        continue;
      }
      const paragraphBlock = collectParagraphBlock(
        lines,
        index,
        (candidateLine) => BLOCK_BOUNDARY_RE.test(candidateLine)
      );
      const inlineContext = createInlineParseContext({ textStyle: activeText });
      const paragraph = parseParagraphBlock(
        paragraphBlock.blockLines,
        activePlacement,
        index + 1,
        activeReverseRows,
        inlineContext
      );
      activeText = inlineContext.textStyle;
      lastParagraphEnd = paragraphBlock.nextIndex - 1;
      const expandedNodes = expandLastColumnParagraph(paragraph, activeReverseRows);
      children.push(...expandedNodes);
      segments.push(...expandedNodes);
      sawRenderableContent = true;
      index = paragraphBlock.nextIndex - 1;
    }
    if (scopeStack.length) throw createSyntaxError("Missing closing brace for content scope.", scopeStack.at(-1).line);
    const names = /* @__PURE__ */ new Set(["ouyang", "fangsong", ...Object.keys(fontSetup ?? {})]);
    const validateFonts = (value) => {
      if (!value || typeof value !== "object") return;
      for (const [key, item] of Object.entries(value)) {
        if (key === "font" && item && !names.has(item)) throw createSyntaxError(`Unknown font "${item}".`, 1);
        if (typeof item === "object") validateFonts(item);
      }
    };
    if (!fragment) {
      const presentationDocument = { layoutSetup, layouts, banxinSetup, banxinStyles, profiles, headingDefaults, headingStyles };
      for (const name of ["default", ...Object.keys(profiles)]) resolvePresentation(presentationDocument, name);
      for (const node of segments) if (node.type === "ProfileChange" && node.name !== "default" && !Object.hasOwn(profiles, node.name)) throw createSyntaxError(`Unknown profile "${node.name}".`, node.lineNumber);
      validateFonts(banxinStyles);
      for (const ftSpec of Object.values(fishtailStyles)) validateFishtailSpec(ftSpec, 1, fishtailStyles);
      validateBanxinTailReferences(banxinSetup, fishtailStyles, 1);
      for (const bs of Object.values(banxinStyles)) validateBanxinTailReferences(bs, fishtailStyles, 1);
      for (const prof of Object.values(profiles)) validateBanxinTailReferences(prof.banxinOverrides, fishtailStyles, 1);
      for (const settings of [...Object.values(headingDefaults), ...Object.values(headingStyles.section), ...Object.values(headingStyles.subsection)]) if (settings.heading) validateFonts(validateHeadingTemplate(settings.heading, 1).children);
      validateFonts(children);
      validateFonts(activeText);
      validateFonts(textDeclarations);
      validateFonts(titlePageSetup);
      validateFonts(layoutSetup);
      validateFonts(layouts);
      validateFonts(banxinSetup?.text);
      validateFonts(meipiSetup);
      for (const preset of Object.values(meipis)) validateFonts(preset);
      validateFonts(sidetextSetup);
      for (const preset of Object.values(sidetexts)) validateFonts(preset);
      validateFonts(sidenoteSetup);
      for (const preset of Object.values(sidenotes)) validateFonts(preset);
      for (const node of segments) {
        if (!Array.isArray(node.tokens)) continue;
        for (const token of node.tokens) {
          if (token.sidetext?.options?.preset && !Object.hasOwn(sidetexts, token.sidetext.options.preset)) {
            throw createSyntaxError(`Unknown sidetext preset "${token.sidetext.options.preset}".`, token.sidetext.lineNumber);
          }
          if (Array.isArray(token.sidenotes)) {
            for (const note of token.sidenotes) {
              if (note.options?.preset && !Object.hasOwn(sidenotes, note.options.preset)) {
                throw createSyntaxError(`Unknown sidenote preset "${note.options.preset}".`, note.lineNumber);
              }
            }
          }
          if (!Array.isArray(token.meipiNotes)) continue;
          for (const note of token.meipiNotes) {
            if (note.options?.preset && !Object.hasOwn(meipis, note.options.preset)) {
              throw createSyntaxError(`Unknown meipi preset "${note.options.preset}".`, note.lineNumber);
            }
          }
        }
      }
      if (layoutSetup || Object.keys(layouts).length) {
        if (!(geometry.frame?.width > 0 && geometry.frame?.height > 0)) throw createSyntaxError("\\setup[layout] requires fixed frame width and height.", 1);
        if (layoutSetup?.format !== "page" && !(banxinSetup?.width > 0)) throw createSyntaxError("Fixed folios require \\setup[banxin] width.", 1);
      }
      if (geometry.frame?.width != null && !layoutSetup) throw createSyntaxError("Fixed frame dimensions require a default \\setup[layout].", 1);
      if (geometry.frame?.width != null !== (geometry.frame?.height != null)) throw createSyntaxError("Specify both frame width and height.", 1);
    }
    if (documentStarted && !documentEnded) {
      throw createSyntaxError("Missing document end (\\end{document}).", lines.length);
    }
    if (sourceMap) {
      const visited = /* @__PURE__ */ new Set();
      const attach = (value) => {
        if (!value || typeof value !== "object" || visited.has(value)) return;
        visited.add(value);
        if (value.lineNumber && sourceMap[value.lineNumber - 1]) {
          value.origin = sourceMap[value.lineNumber - 1];
          value.origins = sourceMap.slice(value.lineNumber - 1, value.lineNumber - 1 + Math.max(1, (value.source ?? "").split("\n").length));
        }
        for (const [key, child] of Object.entries(value)) if (!["origin", "origins"].includes(key)) {
          if (Array.isArray(child)) child.forEach(attach);
          else attach(child);
        }
      };
      children.forEach(attach);
      segments.forEach(attach);
    }
    return {
      syntax: "ctex-v1",
      contentKind: sawRenderableContent ? "renderable" : sawFormatting ? "formatting" : sawFontSetup || sawGeometry || sawMetadata || sawBanxinSetup || sawTitlePageSetup || sawMeipiSetup || sawSidetextSetup || sawSidenoteSetup || seenLayouts.size || seenHeadings.size || seenProfiles.size || seenBanxinStyles.size || seenFishtailStyles.size || seenParlayoutStyles.size || seenMeipis.size || seenSidetexts.size || seenSidenotes.size ? "configuration" : "empty",
      ...Object.keys(profiles).length || Object.keys(banxinStyles).length ? { profiles, banxinStyles } : {},
      ...Object.keys(fishtailStyles).length ? { fishtailStyles } : {},
      ...Object.keys(parlayoutStyles).length ? { parlayoutStyles } : {},
      ...Object.keys(headingDefaults).length || Object.values(headingStyles).some((v) => Object.keys(v).length) ? { headingDefaults, headingStyles } : {},
      ...fontSetup ? { fontSetup } : {},
      ...substitutions ? { substitutions } : {},
      ...layoutSetup || Object.keys(layouts).length ? { layoutSetup: layoutSetup ?? {}, layouts } : {},
      sourceText,
      geometry,
      metadata,
      banxinSetup,
      titlePageSetup,
      meipiSetup,
      meipis,
      sidetextSetup,
      sidetexts,
      sidenoteSetup,
      sidenotes,
      children,
      segments
    };
  }
  function parseTextCommandDocument(sourceText, inherited = null, options = {}) {
    return parseTextDocument(sourceText, inherited, options);
  }
  function parseTextCommandFragment(sourceText, inherited = null) {
    return parseTextDocument(sourceText, inherited, { fragment: true });
  }

  // web/js/project/includes.js
  var INCLUDE_LINE_PATTERN = /^\s*\\(include|input)\s*\{([^{}]+)\}\s*(?:%.*)?$/u;
  var IncludeResolutionError = class extends Error {
    constructor(message, options = {}) {
      super(message, options);
      this.name = "IncludeResolutionError";
    }
  };
  function getParentPath(path2) {
    const parts = path2.split("/");
    parts.pop();
    return parts.join("/");
  }
  function resolveIncludePath(includingPath, requestedPath, extension = ".ctex") {
    const request = String(requestedPath ?? "").trim().replaceAll("\\", "/");
    if (!request) {
      throw new IncludeResolutionError("\\include requires a non-empty path.");
    }
    if (request.startsWith("/") || /^[A-Za-z]:\//u.test(request)) {
      throw new IncludeResolutionError(`Include path "${request}" must be project-relative.`);
    }
    const resolvedParts = [];
    const combined = [getParentPath(includingPath), request].filter(Boolean).join("/");
    for (const part of combined.split("/")) {
      if (!part || part === ".") {
        continue;
      }
      if (part === "..") {
        if (!resolvedParts.length) {
          throw new IncludeResolutionError(`Include path "${request}" escapes the project root.`);
        }
        resolvedParts.pop();
        continue;
      }
      resolvedParts.push(part);
    }
    const resolvedPath = resolvedParts.join("/");
    if (!resolvedPath.toLowerCase().endsWith(extension)) {
      throw new IncludeResolutionError(`Included file "${resolvedPath}" must use the ${extension} extension.`);
    }
    return resolvedPath;
  }
  async function resolveProjectIncludes({ entryPath, sourceText, loadFile }) {
    if (typeof loadFile !== "function") {
      throw new TypeError("resolveProjectIncludes requires a loadFile function.");
    }
    const includedPaths = [];
    async function expandFile(filePath, fileSource, stack) {
      const outputLines = [], sourceMap = [];
      let opening = false, setupDepth = 0;
      const lines = String(fileSource).split(/\r\n|\r|\n/u);
      for (let index = 0; index < lines.length; index += 1) {
        const line = lines[index];
        const plain = normalizeCommandWhitespace(stripLineComment(line));
        if (/^\s*\\begin\{juanopening\}/u.test(plain)) opening = true;
        if (/^\s*\\end\{juanopening\}/u.test(plain)) opening = false;
        const includeMatch = plain.match(INCLUDE_LINE_PATTERN);
        if (includeMatch && (opening || setupDepth > 0)) throw new IncludeResolutionError(`${filePath}:${index + 1}: Imports are not allowed inside opening blocks or setup templates.`);
        if (setupDepth > 0 || /^\s*\\setup\[/u.test(plain)) setupDepth += plain.split("").reduce((n, c, i) => n + (isEscaped(plain, i) ? 0 : c === "[" ? 1 : c === "]" ? -1 : 0), 0);
        if (!includeMatch) {
          outputLines.push(line);
          sourceMap.push({ file: filePath, line: index + 1 });
          continue;
        }
        let includedPath;
        try {
          includedPath = resolveIncludePath(filePath, includeMatch[2].replace(/\\([%{}\[\];:])/gu, "$1"));
        } catch (error) {
          throw new IncludeResolutionError(
            `${filePath}:${index + 1}: ${error instanceof Error ? error.message : "Invalid include path."}`,
            { cause: error }
          );
        }
        if (stack.includes(includedPath)) {
          throw new IncludeResolutionError(
            `${filePath}:${index + 1}: Include cycle detected: ${[...stack, includedPath].join(" -> ")}.`
          );
        }
        let includedSource;
        try {
          includedSource = await loadFile(includedPath);
        } catch (error) {
          throw new IncludeResolutionError(
            `${filePath}:${index + 1}: Unable to include "${includedPath}": ${error instanceof Error ? error.message : "Unable to read file."}`,
            { cause: error }
          );
        }
        if (typeof includedSource !== "string") {
          throw new IncludeResolutionError(`${filePath}:${index + 1}: Included file "${includedPath}" is not text.`);
        }
        includedPaths.push(includedPath);
        const expanded = await expandFile(includedPath, includedSource, [...stack, includedPath]);
        if (includeMatch[1] === "input") {
          try {
            if (["renderable", "formatting"].includes(parseTextCommandFragment(expanded.sourceText).contentKind)) {
              throw new Error("Input files must contain setup only; use \\include for renderable content.");
            }
          } catch (error) {
            throw new IncludeResolutionError(`${filePath}:${index + 1}: Invalid input "${includedPath}": ${error.message}`, { cause: error });
          }
        }
        outputLines.push(expanded.sourceText);
        sourceMap.push(...expanded.sourceMap);
      }
      return { sourceText: outputLines.join("\n"), sourceMap };
    }
    const normalizedEntryPath = String(entryPath ?? "").replaceAll("\\", "/");
    return {
      ...await expandFile(normalizedEntryPath, sourceText, [normalizedEntryPath]),
      includedPaths
    };
  }

  // web/js/project/preview.js
  var CONFIG_HINT_RE = /\\(?:setup|defineprofile|fontsetup|banxinsetup|titlepagesetup|geometry|metadata)\b/u;
  async function prepareProjectPreview({ entryPath, sourcePath, sourceText, loadFile }) {
    const load = (path2) => path2 === sourcePath ? Promise.resolve(sourceText) : loadFile(path2);
    const current = await resolveProjectIncludes({ entryPath: sourcePath, sourceText, loadFile: load });
    if (!entryPath || sourcePath === entryPath) return { ...current, inheritedSetup: null, previewPath: sourcePath };
    const full = await resolveProjectIncludes({ entryPath, sourceText: await load(entryPath), loadFile: load });
    if (CONFIG_HINT_RE.test(current.sourceText)) {
      const preamble2 = await resolveProjectIncludes({ entryPath, sourceText: projectPreambleSource(await load(entryPath)), loadFile: load });
      const inheritedSetup2 = parseTextCommandDocument(preamble2.sourceText);
      const kind = parseTextCommandFragment(current.sourceText, inheritedSetup2).contentKind;
      if (kind === "configuration") return { ...full, inheritedSetup: null, previewPath: entryPath };
    }
    const occurrences = full.includedPaths.filter((path2) => path2 === sourcePath).length;
    if (occurrences > 1) throw new Error(`Cannot preview "${sourcePath}" unambiguously: included more than once.`);
    if (occurrences === 1) return { ...full, inheritedSetup: null, previewPath: sourcePath, previewFile: sourcePath };
    const preamble = await resolveProjectIncludes({ entryPath, sourceText: projectPreambleSource(await load(entryPath)), loadFile: load });
    const inheritedSetup = parseTextCommandDocument(preamble.sourceText);
    return { ...current, includedPaths: [.../* @__PURE__ */ new Set([...preamble.includedPaths, ...current.includedPaths])], inheritedSetup, previewPath: sourcePath };
  }

  // web/js/project/images.js
  async function resolveDocumentImages(document2, { sourcePath = "main.ctex", loadImage }) {
    const cache = /* @__PURE__ */ new Map();
    await Promise.all(document2.segments.filter((node) => node.type === "Image").map(async (node) => {
      try {
        const path2 = resolveIncludePath(node.origin?.file ?? sourcePath, node.path, ".svg");
        if (!cache.has(path2)) cache.set(path2, Promise.resolve().then(() => loadImage(path2)));
        node.asset = await cache.get(path2);
      } catch (error) {
        throw new Error(`${node.origin?.file ?? sourcePath}:${node.origin?.line ?? node.lineNumber}: Image "${node.path}": ${error.message}`);
      }
    }));
    return document2;
  }

  // engine/layout/context.js
  function createLayoutContext(seed = {}) {
    const context = {
      grid: { ...DEFAULT_GRID_CONFIG, ...structuredClone(seed.grid ?? {}) },
      leaf: { ...DEFAULT_LAYOUT_CONFIG, ...structuredClone(seed.leaf ?? {}) },
      frame: { ...DEFAULT_FRAME_STYLE_CONFIG, ...structuredClone(seed.frame ?? {}) },
      token: { ...DEFAULT_TOKEN_STYLE_CONFIG, ...structuredClone(seed.token ?? {}) }
    };
    syncGridConfigDerivedValues(context);
    if (seed.frame) setFrameMetrics(context, seed.frame);
    return context;
  }
  function syncGridConfigDerivedValues(context) {
    const grid = context.grid;
    grid.columnCount = grid.majorColumnCount * 2;
    grid.totalRows = grid.rowCount + grid.reserveRows;
    grid.normalStartRow = grid.reserveRows;
    grid.frameStartRow = grid.reserveRowPlacement === "inside" ? 0 : grid.reserveRows;
  }
  function setGridDimensions(context, majorColumnCount, rowCount, reserveRows) {
    const nextMajorColumnCount = Number.isFinite(majorColumnCount) ? Math.max(1, Math.floor(majorColumnCount)) : context.grid.majorColumnCount;
    const nextRowCount = Number.isFinite(rowCount) ? Math.max(1, Math.floor(rowCount)) : context.grid.rowCount;
    const nextReserveRows = Number.isFinite(reserveRows) ? Math.min(REVERSE_ROW_LIMITS.max, Math.max(REVERSE_ROW_LIMITS.min, Math.floor(reserveRows))) : context.grid.reserveRows;
    context.grid.majorColumnCount = nextMajorColumnCount;
    context.grid.rowCount = nextRowCount;
    context.grid.reserveRows = nextReserveRows;
    syncGridConfigDerivedValues(context);
  }
  function setGridCellMetrics(context, cellWidth, cellHeight) {
    if (Number.isFinite(cellWidth) && cellWidth > 0) {
      context.grid.cellWidth = cellWidth;
    }
    if (Number.isFinite(cellHeight) && cellHeight > 0) {
      context.grid.cellHeight = cellHeight;
    }
    syncGridConfigDerivedValues(context);
  }
  function setFrameMetrics(context, {
    ruleColor,
    showDividers,
    borderStyle,
    borderGap,
    leafMarginTop,
    leafMarginBottom,
    leafMarginSide,
    outerStrokeWidth,
    dividerStrokeWidth,
    simpleStrokeWidth,
    contentTopGap,
    contentBottomGap
  } = {}) {
    if (typeof ruleColor === "string") context.frame.ruleColor = ruleColor;
    if (typeof showDividers === "boolean") context.frame.showDividers = showDividers;
    if (borderStyle === "all" || borderStyle === "sides" || borderStyle === "single") {
      context.frame.borderStyle = borderStyle;
    }
    const resolveVal = (v) => typeof v === "object" && v !== null ? resolveUnitReferenceValue(v, { context }) : v;
    const resolvedBorderGap = resolveVal(borderGap);
    const resolvedOuter = resolveVal(outerStrokeWidth);
    const resolvedDivider = resolveVal(dividerStrokeWidth);
    const resolvedSimple = resolveVal(simpleStrokeWidth);
    const resolvedTopGap = resolveVal(contentTopGap);
    const resolvedBottomGap = resolveVal(contentBottomGap);
    if (Number.isFinite(resolvedBorderGap) && resolvedBorderGap >= 0) {
      context.frame.borderGap = resolvedBorderGap;
    }
    for (const [key, value] of Object.entries({ leafMarginTop, leafMarginBottom, leafMarginSide })) {
      if (Number.isFinite(value) && value >= 0) {
        context.leaf[key] = value;
      }
    }
    if (Number.isFinite(resolvedOuter) && resolvedOuter > 0) {
      context.frame.outerStrokeWidth = resolvedOuter;
    }
    if (Number.isFinite(resolvedDivider) && resolvedDivider > 0) {
      context.frame.dividerStrokeWidth = resolvedDivider;
    }
    if (Number.isFinite(resolvedSimple) && resolvedSimple > 0) {
      context.frame.simpleStrokeWidth = resolvedSimple;
    }
    if (Number.isFinite(resolvedTopGap) && resolvedTopGap >= 0) {
      context.frame.contentTopGap = resolvedTopGap;
    }
    if (Number.isFinite(resolvedBottomGap) && resolvedBottomGap >= 0) {
      context.frame.contentBottomGap = resolvedBottomGap;
    }
  }
  function setTokenTextSizes(context, {
    fullPunctuationXRatio,
    halfPunctuationXRatio,
    fullPunctuationYRatio,
    halfPunctuationYRatio,
    fullPunctuationSizeRatio,
    halfPunctuationSizeRatio,
    fullPunctuationDisplay,
    halfPunctuationDisplay,
    fullAnnotationXRatio,
    halfAnnotationXRatio,
    fullAnnotationYRatio,
    halfAnnotationYRatio,
    fullAnnotationSizeRatio,
    halfAnnotationSizeRatio,
    fullAnnotationBoxWidthRatio,
    halfAnnotationBoxWidthRatio,
    fullAnnotationCenterSizeRatio,
    halfAnnotationCenterSizeRatio,
    fullAnnotationCenterOpacity,
    halfAnnotationCenterOpacity,
    fullAnnotationCornerX,
    fullAnnotationCornerY,
    halfAnnotationCornerX,
    halfAnnotationCornerY,
    fullAnnotationCornerSizeRatio,
    halfAnnotationCornerSizeRatio,
    fullAnnotationStack,
    halfAnnotationStack,
    fullAnnotationStackGap,
    halfAnnotationStackGap,
    fullCjkFontSize,
    fullSmallCjkFontSize,
    halfCjkFontSize,
    halfSmallCjkFontSize
  } = {}) {
    for (const [key, value] of Object.entries({
      fullPunctuationXRatio,
      halfPunctuationXRatio,
      fullAnnotationXRatio,
      halfAnnotationXRatio,
      fullAnnotationYRatio,
      halfAnnotationYRatio,
      fullAnnotationCenterOpacity,
      halfAnnotationCenterOpacity
    })) {
      if (Number.isFinite(value) && value >= 0 && value <= 1) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullPunctuationYRatio,
      halfPunctuationYRatio
    })) {
      if (Number.isFinite(value) && value >= 0 && value <= 1.2) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullPunctuationSizeRatio,
      halfPunctuationSizeRatio,
      fullAnnotationSizeRatio,
      halfAnnotationSizeRatio
    })) {
      if (Number.isFinite(value) && value > 0) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullAnnotationBoxWidthRatio,
      halfAnnotationBoxWidthRatio
    })) {
      if (Number.isFinite(value) && value > 0 && value <= 1) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullAnnotationCenterSizeRatio,
      halfAnnotationCenterSizeRatio
    })) {
      if (Number.isFinite(value) && value > 0 && value <= 2) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullAnnotationCornerSizeRatio,
      halfAnnotationCornerSizeRatio
    })) {
      if (Number.isFinite(value) && value > 0) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullAnnotationCornerX,
      fullAnnotationCornerY,
      halfAnnotationCornerX,
      halfAnnotationCornerY
    })) {
      if (value && typeof value === "object" && Number.isFinite(value.value)) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullAnnotationStack,
      halfAnnotationStack
    })) {
      if (value === "center" || value === "below") context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullAnnotationStackGap,
      halfAnnotationStackGap
    })) {
      if (Number.isFinite(value) && value >= 0) context.token[key] = value;
    }
    for (const [key, value] of Object.entries({
      fullPunctuationDisplay,
      halfPunctuationDisplay
    })) {
      if (typeof value === "boolean") context.token[key] = value;
    }
    if (Number.isFinite(fullCjkFontSize) && fullCjkFontSize > 0) {
      context.token.fullCjkFontSize = fullCjkFontSize;
    }
    if (Number.isFinite(fullSmallCjkFontSize) && fullSmallCjkFontSize > 0) {
      context.token.fullSmallCjkFontSize = fullSmallCjkFontSize;
    }
    if (Number.isFinite(halfCjkFontSize) && halfCjkFontSize > 0) {
      context.token.halfCjkFontSize = halfCjkFontSize;
    }
    if (Number.isFinite(halfSmallCjkFontSize) && halfSmallCjkFontSize > 0) {
      context.token.halfSmallCjkFontSize = halfSmallCjkFontSize;
    }
  }
  function getBaseTokenFontSize(context, kind, _isCjk = true, sizeVariant = "normal") {
    const isSmall = sizeVariant === "small";
    return context.token[kind === "full" ? isSmall ? "fullSmallCjkFontSize" : "fullCjkFontSize" : isSmall ? "halfSmallCjkFontSize" : "halfCjkFontSize"];
  }
  function setTokenTextFonts(context, text = {}) {
    for (const kind of ["full", "half"]) {
      const normal = text[kind]?.normal?.font ?? (kind === "half" ? "fangsong" : "ouyang");
      context.token[`${kind}TextFont`] = normal;
      context.token[`${kind}SmallTextFont`] = text[kind]?.small?.font ?? normal;
    }
  }
  function getTokenTextFont(context, kind, variant = "normal") {
    return context.token[`${kind}${variant === "small" ? "Small" : ""}TextFont`] ?? (kind === "half" ? "fangsong" : "ouyang");
  }
  function rightColumnToLeftIndex(context, column) {
    return context.grid.columnCount - 1 - column;
  }
  function majorColumnToLeftIndex(context, majorColumn) {
    return context.grid.columnCount - 2 - majorColumn;
  }
  function offsetColumns(columns, offsetX) {
    return columns.map((column) => ({ ...column, x: column.x + offsetX }));
  }
  function sortColumnsLeftToRight(columns) {
    return [...columns].sort((first, second) => first.x - second.x);
  }

  // engine/layout/runtime.js
  function resolveLayoutContext(document2, name = null, fallbackMode = "folio", baseContext = createLayoutContext()) {
    const current = baseContext;
    const defaults = document2.layoutSetup ?? { grid: { majorColumnCount: current.grid.majorColumnCount, rowCount: current.grid.rowCount, reserveRows: current.grid.reserveRows } };
    const layout = mergeSettings(defaults, name ? document2.layouts[name] : {});
    const mode = defaults.format ?? (document2.layoutSetup ? "folio" : fallbackMode);
    const banxinWidth = mode === "folio" ? document2.banxinSetup?.width ?? 38 : 0;
    const frame = {
      ...current.frame,
      width: current.grid.columnCount * current.grid.cellWidth * (mode === "folio" ? 2 : 1) + banxinWidth,
      height: (current.grid.totalRows - current.grid.frameStartRow) * current.grid.cellHeight,
      leafMarginTop: current.leaf.leafMarginTop + current.grid.frameStartRow * current.grid.cellHeight,
      leafMarginBottom: current.leaf.leafMarginBottom,
      leafMarginSide: current.leaf.leafMarginSide,
      ...document2.geometry?.frame
    };
    if (banxinWidth >= frame.width) throw new Error("Banxin width must be less than frame width.");
    const context = createLayoutContext();
    const { grid: GRID_CONFIG, leaf: LAYOUT_CONFIG, frame: FRAME_STYLE_CONFIG } = context;
    const grid = layout.grid ?? {};
    const rows = grid.rowCount ?? 18, reserved = grid.reserveRows ?? 0;
    const inside = grid.reserveRowPlacement === "inside";
    if (inside && reserved >= rows) throw new Error("Inside reserved rows must leave at least one ordinary row.");
    GRID_CONFIG.reserveRowPlacement = inside ? "inside" : "outside";
    setGridDimensions(context, grid.majorColumnCount ?? 7, inside ? rows - reserved : rows, reserved);
    setGridCellMetrics(
      context,
      (frame.width - banxinWidth) / (mode === "folio" ? 2 : 1) / GRID_CONFIG.columnCount,
      frame.height / rows
    );
    setFrameMetrics(context, { ...frame, showDividers: layout.showDividers ?? true });
    if (FRAME_STYLE_CONFIG.contentTopGap + FRAME_STYLE_CONFIG.contentBottomGap >= frame.height) throw new Error("Frame gaps leave no content height.");
    FRAME_STYLE_CONFIG.fixedBanxinWidth = banxinWidth;
    const reserveHeight = GRID_CONFIG.frameStartRow * GRID_CONFIG.cellHeight;
    LAYOUT_CONFIG.leafMarginTop = (frame.leafMarginTop ?? 72) - reserveHeight;
    if (LAYOUT_CONFIG.leafMarginTop < 0) throw new Error("Reserved rows exceed the fixed top margin.");
    FRAME_STYLE_CONFIG.dualcolPadding = layout.dualcolPadding ?? 1;
    FRAME_STYLE_CONFIG.dualcolGap = layout.dualcolGap ?? 2 * FRAME_STYLE_CONFIG.dualcolPadding;
    if (2 * FRAME_STYLE_CONFIG.dualcolPadding + FRAME_STYLE_CONFIG.dualcolGap >= GRID_CONFIG.cellWidth * 2) {
      throw new Error("Double-column padding and gap leave no positive text width.");
    }
    setTokenTextFonts(context, layout.text);
    const textMetrics = {};
    for (const kind of ["full", "half"]) {
      for (const [field, suffix] of [["cjk", "CjkFontSize"], ["smallCjk", "SmallCjkFontSize"]]) {
        if (layout.text?.[kind]?.[field] != null) textMetrics[kind + suffix] = layout.text[kind][field];
      }
      for (const [group, prefix] of [["punctuation", "Punctuation"], ["annotation", "Annotation"]]) {
        for (const [field, suffix] of [["x", "XRatio"], ["y", "YRatio"], ["size", "SizeRatio"], ["boxwidth", "BoxWidthRatio"], ["display", "Display"], ["centersize", "CenterSizeRatio"], ["centeropacity", "CenterOpacity"], ["stack", "Stack"], ["stackgap", "StackGap"]]) {
          const value = layout.text?.[kind]?.[group]?.[field];
          if (value != null) textMetrics[kind + prefix + suffix] = value;
        }
      }
      const corner = layout.text?.[kind]?.annotation?.corner;
      if (corner) {
        if (corner.x != null) textMetrics[kind + "AnnotationCornerX"] = corner.x;
        if (corner.y != null) textMetrics[kind + "AnnotationCornerY"] = corner.y;
        if (corner.size != null) textMetrics[kind + "AnnotationCornerSizeRatio"] = corner.size;
      }
    }
    setTokenTextSizes(context, textMetrics);
    for (const settings of Object.values(context)) Object.freeze(settings);
    Object.freeze(context);
    return { context, mode, borderFromReserveRows: grid.borderFromReserveRows ?? false, leafFormat: layout.leaffmt ?? "full" };
  }

  // engine/layout/bounds.js
  function resolveEffectiveVerticalBounds(char, fontName, fontDefinitions = null, fontBounds = null) {
    if (!char || !fontName || !fontBounds) {
      return null;
    }
    const fontEntry = fontBounds[fontName];
    const glyph = fontEntry?.glyphs?.[char];
    if (!glyph) {
      return null;
    }
    const upm = fontEntry.unitsPerEm || 1e3;
    const to1000 = 1e3 / upm;
    const yMin1000 = glyph.yMin * to1000;
    const yMax1000 = glyph.yMax * to1000;
    let effMin = yMin1000;
    let effMax = yMax1000;
    const override = fontDefinitions?.[fontName]?.verticalBounds?.[char];
    if (override) {
      if (override.mode === "fixed") {
        const mid = (yMin1000 + yMax1000) / 2;
        effMin = mid - override.value / 2;
        effMax = mid + override.value / 2;
      } else if (override.mode === "delta") {
        effMin = yMin1000 - override.value / 2;
        effMax = yMax1000 + override.value / 2;
      } else if (override.mode === "trim") {
        effMax = yMax1000 + (override.top ?? 0);
        effMin = yMin1000 - (override.bottom ?? 0);
      }
    }
    const height1000 = Math.max(1, effMax - effMin);
    return {
      heightRatio: height1000 / 1e3,
      midRatio: (effMin + effMax) / 2 / 1e3
    };
  }
  function resolveVerticalMetricHeights(text, fontName, fontBounds = null) {
    if (!text || !fontName || !fontBounds) return null;
    const fontEntry = fontBounds[fontName];
    const advances = fontEntry?.runs?.[text];
    if (!Array.isArray(advances) || !advances.length) return null;
    const upm = fontEntry.unitsPerEm || 1e3;
    return advances.map((adv) => Number.isFinite(adv) && adv > 0 ? adv / upm : 1);
  }
  function collectBoundsSpacingQueries(documentModel, context = null) {
    const byFont = /* @__PURE__ */ new Map();
    const ensure = (fontName) => {
      let entry = byFont.get(fontName);
      if (!entry) {
        entry = { chars: /* @__PURE__ */ new Set(), runs: /* @__PURE__ */ new Set() };
        byFont.set(fontName, entry);
      }
      return entry;
    };
    const addChars = (fontName, text) => {
      if (!fontName || !text) return;
      const entry = ensure(fontName);
      for (const ch of Array.from(String(text))) {
        if (!/[\s\r\n\t]/u.test(ch)) entry.chars.add(ch);
      }
    };
    const addRun = (fontName, text) => {
      if (!fontName || !text) return;
      ensure(fontName).runs.add(String(text));
    };
    const defaultFullFont = context?.token?.fullCjkFont ?? "ouyang";
    const defaultHalfFont = context?.token?.halfCjkFont ?? "ouyang";
    for (const seg of documentModel?.segments ?? []) {
      if (seg?.type !== "TitlePage") continue;
      const cols = seg.setup?.columns ?? [];
      for (let i = 0; i < (seg.columns?.length ?? 0); i += 1) {
        const col = seg.columns[i];
        const dir = cols[i];
        if (!col?.paragraph) continue;
        if (dir?.spacing === "bounds") {
          for (const tok of col.paragraph.tokens ?? []) {
            const kind = tok.kind ?? "full";
            const variant = tok.sizeVariant ?? "normal";
            const scopedFont = tok.textStyle?.[kind]?.[variant]?.font;
            const fontName = scopedFont || dir.font || (kind === "half" ? defaultHalfFont : defaultFullFont);
            addChars(fontName, tok.content ?? "");
          }
        } else if (dir?.spacing === "metrics") {
          const fontName = dir.font || defaultFullFont;
          const text = (col.paragraph.tokens ?? []).map((tok) => tok.content ?? "").join("");
          addRun(fontName, text);
        }
      }
    }
    const collectBanxin = (banxinSetup) => {
      if (!banxinSetup) return;
      const fullFont = banxinSetup.text?.full?.font || defaultFullFont;
      const halfFont = banxinSetup.text?.half?.font || defaultHalfFont;
      for (const part of banxinSetup.parts ?? []) {
        for (const [key, font] of [["full", fullFont], ["both", halfFont], ["left", halfFont], ["right", halfFont]]) {
          const slot = part?.[key];
          if (!slot?.text) continue;
          if (slot.spacing === "bounds") addChars(font, slot.text);
          else if (slot.spacing === "metrics") addRun(font, Array.from(String(slot.text)).filter((c) => !/[\s\r\n\t]/u.test(c)).join(""));
        }
      }
    };
    collectBanxin(documentModel?.banxinSetup);
    for (const seg of documentModel?.segments ?? []) {
      if (seg?.banxinOverride) collectBanxin(seg.banxinOverride);
    }
    return [...byFont.entries()].map(([font, entry]) => ({
      font,
      chars: [...entry.chars].join(""),
      runs: [...entry.runs]
    }));
  }

  // engine/layout/frame_content.js
  function clampContentHeight(context, height) {
    return Math.max(0, height - context.frame.contentTopGap - context.frame.contentBottomGap);
  }
  function getFrameContentBox(context, top, height) {
    const contentHeight = clampContentHeight(context, height);
    return {
      top: top + context.frame.contentTopGap,
      height: contentHeight,
      bottom: top + context.frame.contentTopGap + contentHeight
    };
  }
  function getBorderColumnContentMetrics(context, borderColumn) {
    const fallbackHeight = context.grid.totalRows * context.grid.cellHeight;
    const column = borderColumn ?? {
      top: 0,
      height: fallbackHeight
    };
    const logicalTopRow = Math.round(column.top / context.grid.cellHeight);
    const logicalRowCount = Math.max(1, Math.round(column.height / context.grid.cellHeight));
    const contentBox = getFrameContentBox(context, column.top, column.height);
    return {
      logicalTopRow,
      logicalRowCount,
      rowHeight: contentBox.height / logicalRowCount,
      contentTop: contentBox.top,
      contentHeight: contentBox.height,
      contentBottom: contentBox.bottom
    };
  }
  function getPlacementBoxMetrics(context, borderColumns, pageMajorColumn, row) {
    const borderColumn = borderColumns.find((column) => column.pageMajorColumn === pageMajorColumn) ?? null;
    const metrics = getBorderColumnContentMetrics(context, borderColumn);
    return {
      top: metrics.contentTop + (row - metrics.logicalTopRow) * metrics.rowHeight,
      height: metrics.rowHeight
    };
  }

  // engine/layout/images.js
  function fitColumnImage(context, node, startMajorColumn) {
    const { grid } = context;
    if (!Number.isSafeInteger(node.cols) || node.cols < 1 || node.cols > grid.majorColumnCount) {
      throw new Error(`Line ${node.lineNumber}: Image cols must be between 1 and ${grid.majorColumnCount} for the active half-leaf.`);
    }
    const asset = node.asset;
    if (!asset || !Array.isArray(asset.viewBox) || asset.viewBox.length !== 4 || !asset.viewBox.every(Number.isFinite) || asset.viewBox[2] <= 0 || asset.viewBox[3] <= 0 || typeof asset.markup !== "string") {
      throw new Error(`Line ${node.lineNumber}: Image asset "${node.path}" has not been loaded or is invalid.`);
    }
    const reservedWidth = node.cols * 2 * grid.cellWidth;
    const content = getFrameContentBox(context, grid.normalStartRow * grid.cellHeight, grid.rowCount * grid.cellHeight);
    const left2 = (grid.columnCount - startMajorColumn - node.cols * 2) * grid.cellWidth;
    const scale = Math.min(reservedWidth / asset.viewBox[2], content.height / asset.viewBox[3]);
    const width = asset.viewBox[2] * scale, height = asset.viewBox[3] * scale;
    return {
      left: left2 + (reservedWidth - width) / 2,
      top: content.top + (content.height - height) / 2,
      width,
      height,
      viewBox: asset.viewBox,
      markup: asset.markup,
      reserved: { left: left2, top: content.top, width: reservedWidth, height: content.height }
    };
  }

  // engine/layout/attributions.js
  function computeAttributionGroups(entries) {
    const nCols = entries.length;
    const maxParts = Math.min(MAX_ATTRIBUTION_PARTS, Math.max(0, ...entries.map((e) => e.parts.length)));
    const getUnits = (e, p) => e.partUnits?.[p] ?? buildAttributionPartUnits(e.parts[p] ?? "", e.lineNumber ?? 1);
    const partMax = [];
    for (let p = 0; p < maxParts; p++) {
      partMax[p] = Math.max(0, ...entries.map((e) => getUnits(e, p).length));
    }
    const groups = [];
    for (let p = 0; p < maxParts; p++) {
      const maxLen = partMax[p];
      if (!maxLen) continue;
      let i = 0;
      while (i < nCols) {
        const val = entries[i].parts[p] ?? "";
        if (!val) {
          i += 1;
          continue;
        }
        let j = i;
        while (j + 1 < nCols && (entries[j + 1].parts[p] ?? "") === val) {
          j += 1;
        }
        groups.push({
          partIndex: p,
          startCol: i,
          endCol: j,
          units: getUnits(entries[i], p),
          maxLen,
          lineNumber: entries[i].lineNumber,
          origin: entries[i].origin ?? null
        });
        i = j + 1;
      }
    }
    return { partMax, groups };
  }
  function layoutAttributions(context, segment, startMajorColumn, borderColumns) {
    const { grid: G } = context;
    const entries = segment.entries ?? [];
    const gap = segment.options?.gap ?? 0;
    const valign = segment.options?.valign ?? "top";
    const topMargin = segment.options?.top ?? 0;
    const bottomMargin = segment.options?.bottom ?? 0;
    const { partMax, groups } = computeAttributionGroups(entries);
    const activeParts = partMax.filter((len) => len > 0);
    const totalContentRows = activeParts.reduce((sum, len) => sum + len, 0) + Math.max(0, activeParts.length - 1) * gap;
    const effectiveTopRow = G.normalStartRow + topMargin;
    const effectiveBottomRow = G.totalRows - bottomMargin;
    const availRows = effectiveBottomRow - effectiveTopRow;
    if (availRows <= 0) {
      const err = new Error(`Attributions top (${topMargin}) and bottom (${bottomMargin}) margins leave no available rows in column.`);
      err.name = "LayoutError";
      err.lineNumber = segment.lineNumber ?? null;
      throw err;
    }
    if (totalContentRows > availRows) {
      const err = new Error(`Attributions block requires ${totalContentRows} rows, exceeding available ${availRows} rows (after top/bottom margins).`);
      err.name = "LayoutError";
      err.lineNumber = segment.lineNumber ?? null;
      throw err;
    }
    const startRow = valign === "bottom" ? effectiveBottomRow - totalContentRows : effectiveTopRow;
    const partTopRow = [];
    let cursorRow = startRow;
    for (let p = 0; p < partMax.length; p++) {
      if (!partMax[p]) continue;
      partTopRow[p] = cursorRow;
      cursorRow += partMax[p] + gap;
    }
    const refBorderCol = borderColumns[0] ?? null;
    const metrics = getBorderColumnContentMetrics(context, refBorderCol);
    const colCenterX = (c) => (majorColumnToLeftIndex(context, startMajorColumn + c * 2) + 1) * G.cellWidth;
    const placements = [];
    const cutsByMajorCol = /* @__PURE__ */ new Map();
    for (const g of groups) {
      const topRow = partTopRow[g.partIndex];
      const x = (colCenterX(g.startCol) + colCenterX(g.endCol)) / 2;
      const yFirst = metrics.contentTop + (topRow + 0.5 - metrics.logicalTopRow) * metrics.rowHeight;
      const yLast = metrics.contentTop + (topRow + g.maxLen - 0.5 - metrics.logicalTopRow) * metrics.rowHeight;
      const n = g.units.length;
      const halfOffset = G.cellWidth * 0.5;
      for (let k = 0; k < n; k++) {
        let y;
        if (n === 1) {
          y = (yFirst + yLast) / 2;
        } else if (n === g.maxLen) {
          y = yFirst + k * metrics.rowHeight;
        } else {
          y = yFirst + k / (n - 1) * (yLast - yFirst);
        }
        const u = g.units[k];
        if (u.kind === "full") {
          placements.push({
            kind: "full",
            character: u.token.content,
            x,
            y,
            partIndex: g.partIndex,
            startCol: g.startCol,
            endCol: g.endCol,
            lineNumber: g.lineNumber,
            origin: g.origin
          });
        } else if (u.kind === "dcol") {
          if (u.right) {
            placements.push({
              kind: "half",
              character: u.right.content,
              x: x + halfOffset,
              y,
              partIndex: g.partIndex,
              startCol: g.startCol,
              endCol: g.endCol,
              lineNumber: g.lineNumber,
              origin: g.origin
            });
          }
          if (u.left) {
            placements.push({
              kind: "half",
              character: u.left.content,
              x: x - halfOffset,
              y,
              partIndex: g.partIndex,
              startCol: g.startCol,
              endCol: g.endCol,
              lineNumber: g.lineNumber,
              origin: g.origin
            });
          }
        } else {
          placements.push({
            kind: "half",
            character: u.token.content,
            x: u.kind === "lcol" ? x - halfOffset : x + halfOffset,
            y,
            partIndex: g.partIndex,
            startCol: g.startCol,
            endCol: g.endCol,
            lineNumber: g.lineNumber,
            origin: g.origin
          });
        }
      }
      const span = g.endCol - g.startCol + 1;
      if (span % 2 === 0) {
        const leftLogicalCol = (g.startCol + g.endCol + 1) / 2;
        const pageMajorCol = startMajorColumn + leftLogicalCol * 2;
        const pad = metrics.rowHeight * 0.15;
        const cutTop = yFirst - metrics.rowHeight * 0.5 - pad;
        const cutBottom = yLast + metrics.rowHeight * 0.5 + pad;
        if (!cutsByMajorCol.has(pageMajorCol)) cutsByMajorCol.set(pageMajorCol, []);
        cutsByMajorCol.get(pageMajorCol).push([cutTop, cutBottom]);
      }
    }
    return { placements, cutsByMajorCol };
  }

  // engine/layout/hierarchy.js
  function renderHierarchyHeading(node, settings, metadata, document2) {
    const source = settings.heading ?? "\\meta[." + node.type.toLowerCase() + "-full]";
    const resolved = resolveMetadataReferences(source, metadata, node.lineNumber);
    const parsed = parseTextCommandFragment(resolved, document2);
    if (!parsed.segments.length) {
      const error = new Error(node.lineNumber ? `Line ${node.lineNumber}: Heading template rendered no content.` : "Heading template rendered no content.");
      error.name = "SyntaxError";
      error.lineNumber = node.lineNumber ?? null;
      throw error;
    }
    const level = node.type === "Section" ? 2 : 3;
    return parsed.segments.map((segment, idx) => ({
      ...segment,
      lineNumber: node.lineNumber,
      origin: node.origin,
      origins: node.origins,
      headingLevel: level,
      ...idx === 0 ? { headingTitle: node.fullName, outlineAnchor: true } : {}
    }));
  }
  var rank = { Juan: 0, Section: 1, Subsection: 2 };
  function compileHierarchy(document2) {
    if (!document2.segments.some((n) => n.type === "Section" || n.type === "Subsection" || n.type === "ProfileChange" || n.openingSource != null)) return document2;
    const segments = [], layouts = { ...document2.layouts };
    let profile = "default", juan = null, juanLayout = null, section = null, metadata = createInitialDynamicMetadata2(document2.metadata), serial = 0;
    let applied = resolvePresentation(document2);
    const context = () => structuredClone(metadata);
    const opening = (node, meta, owner) => {
      const head = { ...structuredClone(node.headingParagraph), origin: owner.origin, origins: owner.origins, lineNumber: owner.lineNumber };
      if (owner.type === "Juan") {
        head.headingLevel = 1;
        head.headingTitle = node.fullName;
        head.outlineAnchor = true;
      } else {
        delete head.outlineAnchor;
      }
      const result = [head];
      if (node.openingSource != null) {
        const source = resolveMetadataReferences(node.openingSource, meta, node.openingLine);
        result.push(...parseTextCommandFragment(source, document2).segments.map((n) => ({ ...n, origin: owner.origin, origins: owner.origins, lineNumber: owner.lineNumber })));
      }
      return result;
    };
    for (let i = 0; i < document2.segments.length; ) {
      const node = document2.segments[i];
      if (node.type === "ProfileChange") {
        profile = node.name;
        i++;
        continue;
      }
      if (!(node.type in rank)) {
        segments.push({ ...node, hierarchyContext: context() });
        i++;
        continue;
      }
      const events = [];
      let lastRank = -1, forceFolio = false, forcePage = false, reset = false;
      while (i < document2.segments.length) {
        const event = document2.segments[i];
        if (!(event.type in rank) || rank[event.type] <= lastRank) break;
        lastRank = rank[event.type];
        if (event.type === "Juan") {
          juan = event;
          juanLayout = event.layoutName ?? null;
          section = null;
          metadata = createJuanMetadataContext(document2.metadata, event.abbreviation, event.fullName);
          forceFolio = true;
          reset = true;
        } else if (event.type === "Section") {
          section = event;
          metadata = { ...metadata, section: event.abbreviation, "section-full": event.fullName, subsection: "", "subsection-full": "" };
        } else {
          if (!section) throw new Error(`Line ${event.lineNumber}: Subsection requires an active section.`);
          metadata = { ...metadata, subsection: event.abbreviation, "subsection-full": event.fullName };
        }
        const settings = resolvePresentation(document2, profile, juanLayout);
        const heading = event.type === "Section" ? settings.section : settings.subsection;
        if (event.type !== "Juan") {
          forceFolio ||= heading.break === "folio";
          forcePage ||= heading.break === "page";
          reset ||= heading.resetleaf;
        }
        forceFolio ||= JSON.stringify(settings.layout) !== JSON.stringify(applied.layout) || JSON.stringify(settings.banxin) !== JSON.stringify(applied.banxin);
        applied = settings;
        events.push({ event, settings });
        i++;
      }
      const meta = context(), paragraphs = [];
      let printedJuan = false;
      for (const { event, settings } of events) {
        if (event.type === "Juan") {
          paragraphs.push(...opening(event, meta, event));
          printedJuan = true;
          continue;
        }
        const heading = event.type === "Section" ? settings.section : settings.subsection;
        if (event.type === "Section" && heading.repeatopening === "juan" && !printedJuan) {
          if (!juan) throw new Error(`Line ${event.lineNumber}: repeatopening:.juan requires an active juan.`);
          paragraphs.push(...opening(juan, meta, event));
          printedJuan = true;
        }
        paragraphs.push(...renderHierarchyHeading(event, heading, meta, document2));
      }
      const group = "heading-" + serial++;
      for (const [index, paragraph] of paragraphs.entries()) {
        paragraph.headingGroup = group;
        paragraph.paragraphId = group + ":" + index;
        paragraph.hierarchyContext = meta;
      }
      if (forceFolio) {
        let layoutName = "__hierarchy_" + serial;
        while (Object.hasOwn(layouts, layoutName)) layoutName += "_";
        layouts[layoutName] = applied.layoutOverrides;
        segments.push({
          type: "Juan",
          abbreviation: metadata.juan,
          fullName: metadata["juan-full"],
          headingParagraph: paragraphs[0],
          hierarchyBoundary: true,
          metadataOverride: meta,
          resetleaf: reset,
          requiredOpeningCount: paragraphs.length,
          banxinOverride: applied.banxin,
          layoutName,
          origin: node.origin,
          lineNumber: node.lineNumber
        });
        segments.push(...paragraphs.slice(1));
      } else {
        if (forcePage) {
          segments.push({ type: "FlowBreak", breakKind: "page", soft: true, origin: node.origin, lineNumber: node.lineNumber });
        }
        segments.push(...paragraphs);
      }
    }
    return { ...document2, segments, layouts };
  }

  // engine/layout/placement.js
  function createPlacementHelpers(runtime) {
    function createLayoutError(message, segment) {
      const prefix = segment?.lineNumber ? `Line ${segment.lineNumber}: ` : "";
      return new Error(`${prefix}${message}`);
    }
    function getBorderColumnMetrics(borderFromReserveRows = false) {
      const topRow = borderFromReserveRows ? 0 : runtime.grid.frameStartRow;
      return {
        topRow,
        top: topRow * runtime.grid.cellHeight,
        height: (runtime.grid.totalRows - topRow) * runtime.grid.cellHeight
      };
    }
    function getDefaultBodyColumnHeight() {
      return runtime.grid.rowCount * runtime.grid.cellHeight;
    }
    function getDefaultBodyBottomRowExclusive() {
      return runtime.grid.normalStartRow + runtime.grid.rowCount;
    }
    function createOccupancy(columnCount, rowCount = runtime.grid.totalRows) {
      return Array.from({ length: rowCount }, () => Array(columnCount).fill(false));
    }
    function collectMajorColumnRows(occupancy, majorColumn, rowLimitExclusive) {
      const rightRows = [];
      const leftRows = [];
      for (let row = 0; row < rowLimitExclusive; row += 1) {
        if (!occupancy[row][majorColumn]) {
          rightRows.push(row);
        }
      }
      for (let row = 0; row < rowLimitExclusive; row += 1) {
        if (!occupancy[row][majorColumn + 1]) {
          leftRows.push(row);
        }
      }
      return { rightRows, leftRows };
    }
    function getColumnTopRow(firstMajorColumnTopRow, defaultTopRow, majorColumn) {
      return majorColumn === 0 ? firstMajorColumnTopRow : defaultTopRow;
    }
    function findNextFullSlot(occupancy, columnCount, firstMajorColumnTopRow, defaultTopRow, rowLimitExclusive, minimumMajorColumn = 0) {
      for (let majorColumn = minimumMajorColumn; majorColumn <= columnCount - 2; majorColumn += 2) {
        const startRow = getColumnTopRow(firstMajorColumnTopRow, defaultTopRow, majorColumn);
        for (let row = startRow; row < rowLimitExclusive; row += 1) {
          if (!occupancy[row][majorColumn] && !occupancy[row][majorColumn + 1]) {
            return { majorColumn, row };
          }
        }
      }
      return null;
    }
    function findFirstMajorColumnWithFreeCells(occupancy, columnCount, firstMajorColumnTopRow, defaultTopRow, rowLimitExclusive, minimumMajorColumn = 0) {
      for (let majorColumn = minimumMajorColumn; majorColumn <= columnCount - 2; majorColumn += 2) {
        const startRow = getColumnTopRow(firstMajorColumnTopRow, defaultTopRow, majorColumn);
        for (let row = startRow; row < rowLimitExclusive; row += 1) {
          if (!occupancy[row][majorColumn] || !occupancy[row][majorColumn + 1]) {
            return majorColumn;
          }
        }
      }
      return null;
    }
    function createSegmentLayoutContext(segment, labelStart, availableColumns, layoutWindow) {
      return {
        segment,
        firstMajorColumnTopRow: layoutWindow.firstMajorColumnTopRow,
        defaultTopRow: layoutWindow.defaultTopRow,
        rowLimitExclusive: layoutWindow.rowLimitExclusive,
        baseBottomRow: layoutWindow.baseBottomRow,
        rightAlign: layoutWindow.rightAlign,
        occupancy: createOccupancy(availableColumns, Math.max(runtime.grid.totalRows, layoutWindow.rowLimitExclusive)),
        placements: [],
        nextLabel: labelStart,
        maxUsedColumn: -1,
        availableColumns,
        minimumMajorColumn: 0
      };
    }
    function noteUsedColumn(context, column) {
      if (column > context.maxUsedColumn) {
        context.maxUsedColumn = column;
      }
    }
    function placeFull(context, majorColumn, row, token) {
      context.occupancy[row][majorColumn] = true;
      context.occupancy[row][majorColumn + 1] = true;
      context.placements.push({
        kind: "full",
        majorColumn,
        row,
        label: context.nextLabel,
        token
      });
      noteUsedColumn(context, majorColumn + 1);
      context.nextLabel += 1;
    }
    function placeHalf(context, column, row, token) {
      context.occupancy[row][column] = true;
      context.placements.push({
        kind: "half",
        column,
        row,
        label: context.nextLabel,
        token
      });
      noteUsedColumn(context, column);
      context.nextLabel += 1;
    }
    function placeAnchoredHalf(context, majorColumn, row, side, token) {
      const column = side === "right" ? majorColumn : majorColumn + 1;
      placeHalf(context, column, row, token);
    }
    function getHalfRunVariant(token) {
      return token?.smallVariant === "flow" ? "flow" : "balanced";
    }
    function areSameHalfRunType(referenceToken, candidateToken) {
      return candidateToken.type === TOKEN_TYPES.HALF && getHalfRunVariant(referenceToken) === getHalfRunVariant(candidateToken);
    }
    function consumeTrailingHalfRun(tokens, startIndex) {
      const run = [];
      const referenceToken = tokens[startIndex];
      if (!referenceToken || referenceToken.type !== TOKEN_TYPES.HALF) {
        return run;
      }
      while (startIndex + run.length < tokens.length && areSameHalfRunType(referenceToken, tokens[startIndex + run.length])) {
        run.push(tokens[startIndex + run.length]);
      }
      return run;
    }
    function sealMajorColumn(context, majorColumn, startRow) {
      for (let row = startRow; row < context.rowLimitExclusive; row += 1) {
        context.occupancy[row][majorColumn] = true;
        context.occupancy[row][majorColumn + 1] = true;
      }
    }
    function placeHalfRun(context, majorColumn, startRow, halfTokens) {
      let offset = 0;
      const runVariant = getHalfRunVariant(halfTokens[0]);
      let finalMajorColumn = null;
      let finalMajorColumnSealRow = null;
      for (let currentMajorColumn = majorColumn; currentMajorColumn <= context.availableColumns - 2; currentMajorColumn += 2) {
        if (offset >= halfTokens.length) {
          break;
        }
        const { rightRows, leftRows } = collectMajorColumnRows(
          context.occupancy,
          currentMajorColumn,
          context.rowLimitExclusive
        );
        const eligibleRightRows = currentMajorColumn === majorColumn ? rightRows.filter((row) => row >= startRow) : rightRows.filter((row) => row >= getColumnTopRow(context.firstMajorColumnTopRow, context.defaultTopRow, currentMajorColumn));
        const eligibleLeftRows = currentMajorColumn === majorColumn ? leftRows.filter((row) => row >= startRow) : leftRows.filter((row) => row >= getColumnTopRow(context.firstMajorColumnTopRow, context.defaultTopRow, currentMajorColumn));
        const take = Math.min(
          halfTokens.length - offset,
          eligibleRightRows.length + eligibleLeftRows.length
        );
        const isFinalMajorColumn = offset + take >= halfTokens.length;
        const useFlowFinalPlacement = runVariant === "flow" && isFinalMajorColumn;
        const rightCount = useFlowFinalPlacement ? Math.min(take, eligibleRightRows.length) : Math.min(Math.ceil(take / 2), eligibleRightRows.length);
        const leftCount = useFlowFinalPlacement ? Math.min(take - rightCount, eligibleLeftRows.length) : Math.min(Math.floor(take / 2), eligibleLeftRows.length);
        for (let index = 0; index < rightCount; index += 1) {
          placeHalf(context, currentMajorColumn, eligibleRightRows[index], halfTokens[offset]);
          offset += 1;
        }
        for (let index = 0; index < leftCount; index += 1) {
          placeHalf(context, currentMajorColumn + 1, eligibleLeftRows[index], halfTokens[offset]);
          offset += 1;
        }
        if (useFlowFinalPlacement) {
          finalMajorColumn = currentMajorColumn;
          finalMajorColumnSealRow = currentMajorColumn === majorColumn ? startRow : getColumnTopRow(context.firstMajorColumnTopRow, context.defaultTopRow, currentMajorColumn);
        }
      }
      if (finalMajorColumn !== null && finalMajorColumnSealRow !== null) {
        sealMajorColumn(context, finalMajorColumn, finalMajorColumnSealRow);
      }
      return offset;
    }
    return {
      createLayoutError,
      getBorderColumnMetrics,
      getDefaultBodyColumnHeight,
      getDefaultBodyBottomRowExclusive,
      createOccupancy,
      collectMajorColumnRows,
      getColumnTopRow,
      findNextFullSlot,
      findFirstMajorColumnWithFreeCells,
      createSegmentLayoutContext,
      noteUsedColumn,
      placeFull,
      placeHalf,
      placeAnchoredHalf,
      getHalfRunVariant,
      areSameHalfRunType,
      consumeTrailingHalfRun,
      sealMajorColumn,
      placeHalfRun
    };
  }

  // engine/scene/decorations/border.js
  function createTopProfile(columns) {
    const points = [];
    const first = columns[0];
    points.push([first.x, first.top]);
    for (const column of columns) {
      points.push([column.x, column.top]);
      points.push([column.x + column.width, column.top]);
    }
    return points;
  }
  function createBottomProfile(columns) {
    const points = [];
    for (let index = columns.length - 1; index >= 0; index -= 1) {
      const column = columns[index];
      const bottom = column.top + column.height;
      points.push([column.x + column.width, bottom]);
      points.push([column.x, bottom]);
    }
    return points;
  }
  function roundCoord(value) {
    return Math.round(value * 1e9) / 1e9;
  }
  function simplifyOrthogonalPolygon(points) {
    const deduped = [];
    for (const rawPoint of points) {
      const point = rawPoint.map(roundCoord);
      const previous = deduped[deduped.length - 1];
      if (!previous || previous[0] !== point[0] || previous[1] !== point[1]) {
        deduped.push([...point]);
      }
    }
    if (deduped.length > 1 && deduped[0][0] === deduped[deduped.length - 1][0] && deduped[0][1] === deduped[deduped.length - 1][1]) {
      deduped.pop();
    }
    let changed = true;
    while (changed && deduped.length > 2) {
      changed = false;
      for (let index = 0; index < deduped.length; index += 1) {
        const previous = deduped[(index - 1 + deduped.length) % deduped.length];
        const current = deduped[index];
        const next = deduped[(index + 1) % deduped.length];
        const sameX = previous[0] === current[0] && current[0] === next[0];
        const sameY = previous[1] === current[1] && current[1] === next[1];
        if (sameX || sameY) {
          deduped.splice(index, 1);
          changed = true;
          break;
        }
      }
    }
    return deduped;
  }
  function intersectOrthogonalEdges(firstEdge, secondEdge) {
    if (firstEdge.type === "h" && secondEdge.type === "v") {
      return [secondEdge.value, firstEdge.value];
    }
    if (firstEdge.type === "v" && secondEdge.type === "h") {
      return [firstEdge.value, secondEdge.value];
    }
    throw new Error("Expected orthogonal consecutive edges.");
  }
  function createOffsetPolygon(points, offsetX, offsetY = offsetX) {
    if (offsetX === 0 && offsetY === 0) {
      return points;
    }
    const offsetEdges = points.map((point, index) => {
      const next = points[(index + 1) % points.length];
      const dx = next[0] - point[0];
      const dy = next[1] - point[1];
      if (dx !== 0) {
        return {
          type: "h",
          value: point[1] - Math.sign(dx) * offsetY
        };
      }
      return {
        type: "v",
        value: point[0] + Math.sign(dy) * offsetX
      };
    });
    const offsetPoints = [];
    for (let index = 0; index < points.length; index += 1) {
      const previousEdge = offsetEdges[(index - 1 + offsetEdges.length) % offsetEdges.length];
      const currentEdge = offsetEdges[index];
      offsetPoints.push(intersectOrthogonalEdges(previousEdge, currentEdge));
    }
    return offsetPoints;
  }
  function getBorderGapOffset(borderGap = DEFAULT_FRAME_STYLE_CONFIG.borderGap, outerStrokeWidth = DEFAULT_FRAME_STYLE_CONFIG.outerStrokeWidth, dividerStrokeWidth = DEFAULT_FRAME_STYLE_CONFIG.dividerStrokeWidth) {
    if (borderGap === 0) {
      return -(outerStrokeWidth - dividerStrokeWidth) / 2;
    }
    return -(borderGap + (outerStrokeWidth + dividerStrokeWidth) / 2);
  }
  function getBorderStyleInsets(borderGap = DEFAULT_FRAME_STYLE_CONFIG.borderGap, borderStyle = "all", outerStrokeWidth = DEFAULT_FRAME_STYLE_CONFIG.outerStrokeWidth, dividerStrokeWidth = DEFAULT_FRAME_STYLE_CONFIG.dividerStrokeWidth) {
    const gapOffset = getBorderGapOffset(borderGap, outerStrokeWidth, dividerStrokeWidth);
    const mergedOffset = getBorderGapOffset(0, outerStrokeWidth, dividerStrokeWidth);
    if (borderStyle === "single") return [mergedOffset, mergedOffset];
    if (borderStyle === "sides") return [gapOffset, mergedOffset];
    return [gapOffset, gapOffset];
  }
  function createPolygonPath(columns, insetX = 0, insetY = insetX) {
    if (!columns.length) {
      return "";
    }
    const topProfile = createTopProfile(columns);
    const bottomProfile = createBottomProfile(columns);
    const firstBottom = bottomProfile[bottomProfile.length - 1];
    const points = simplifyOrthogonalPolygon([firstBottom, ...topProfile, ...bottomProfile]);
    const offsetPoints = createOffsetPolygon(points, -insetX, -insetY);
    const [startX, startY] = offsetPoints[0].map(roundCoord);
    const commands = [`M ${startX} ${startY}`];
    for (let index = 1; index < offsetPoints.length; index += 1) {
      const [x, y] = offsetPoints[index].map(roundCoord);
      commands.push(`L ${x} ${y}`);
    }
    commands.push("Z");
    return commands.join(" ");
  }
  function getBorderDrawingData(columns, borderGap = DEFAULT_FRAME_STYLE_CONFIG.borderGap, {
    showDividers = true,
    borderStyle = "all",
    outerStrokeWidth = DEFAULT_FRAME_STYLE_CONFIG.outerStrokeWidth,
    dividerStrokeWidth = DEFAULT_FRAME_STYLE_CONFIG.dividerStrokeWidth
  } = {}) {
    columns = sortColumnsLeftToRight(columns);
    if (!columns.length) {
      return {
        path: "",
        lines: []
      };
    }
    const lines = [];
    for (const column of columns) {
      lines.push({
        className: "majorcolumn-divider",
        x1: column.x,
        y1: column.top,
        x2: column.x + column.width,
        y2: column.top
      });
      lines.push({
        className: "majorcolumn-divider",
        x1: column.x,
        y1: column.top + column.height,
        x2: column.x + column.width,
        y2: column.top + column.height
      });
    }
    const firstColumn = columns[0];
    lines.push({
      className: "majorcolumn-divider",
      x1: firstColumn.x,
      y1: firstColumn.top,
      x2: firstColumn.x,
      y2: firstColumn.top + firstColumn.height
    });
    for (let index = 0; index < columns.length - 1; index += 1) {
      const current = columns[index];
      const next = columns[index + 1];
      if (current.imageGroup && current.imageGroup === next.imageGroup) continue;
      const x = current.x + current.width;
      const top = Math.min(current.top, next.top);
      const bottom = Math.max(current.top + current.height, next.top + next.height);
      if (!showDividers && !current.isGap && !next.isGap) {
        const sharedTop = Math.max(current.top, next.top);
        const sharedBottom = Math.min(current.top + current.height, next.top + next.height);
        for (const [y1, y2] of [[top, sharedTop], [sharedBottom, bottom]]) {
          if (y2 > y1) lines.push({
            className: "majorcolumn-divider",
            x1: x,
            y1,
            x2: x,
            y2
          });
        }
        continue;
      }
      const cuts = (current.dividerCutsRight ?? []).slice().sort((a, b) => a[0] - b[0]);
      if (cuts.length) {
        let yCursor = top;
        for (const [cy0, cy1] of cuts) {
          const segEnd = Math.min(bottom, cy0);
          if (segEnd > yCursor) {
            lines.push({
              className: "majorcolumn-divider",
              x1: x,
              isInnerDivider: true,
              y1: yCursor,
              x2: x,
              y2: segEnd
            });
          }
          yCursor = Math.max(yCursor, cy1);
        }
        if (yCursor < bottom) {
          lines.push({
            className: "majorcolumn-divider",
            x1: x,
            isInnerDivider: true,
            y1: yCursor,
            x2: x,
            y2: bottom
          });
        }
        continue;
      }
      lines.push({
        className: "majorcolumn-divider",
        x1: x,
        isInnerDivider: true,
        y1: top,
        x2: x,
        y2: bottom
      });
    }
    const lastColumn = columns[columns.length - 1];
    lines.push({
      className: "majorcolumn-divider",
      x1: lastColumn.x + lastColumn.width,
      y1: lastColumn.top,
      x2: lastColumn.x + lastColumn.width,
      y2: lastColumn.top + lastColumn.height
    });
    const [insetX, insetY] = getBorderStyleInsets(
      borderGap,
      borderStyle,
      outerStrokeWidth,
      dividerStrokeWidth
    );
    return {
      path: createPolygonPath(columns, insetX, insetY),
      lines
    };
  }

  // engine/layout/title_page.js
  function createTitlePageHelpers(runtime, { createLayoutError, layoutSegmentSliceWithWindow }) {
    function createDefaultTitlePageSetup() {
      return {
        ratios: [1],
        dividers: [],
        columns: [{
          valign: "center",
          top: 0,
          bottom: 0,
          font: null,
          size: 1,
          pointSizePt: null,
          step: 0
        }]
      };
    }
    function createTitlePageLayoutWindow(rowCount) {
      return {
        defaultTopRow: 0,
        firstMajorColumnTopRow: 0,
        rowLimitExclusive: rowCount,
        baseBottomRow: rowCount - 1,
        rightAlign: false
      };
    }
    function getTitlePageBaseFontSize(kind, token) {
      const isCjk = isCjkText(token?.content ?? "");
      const variant = token?.sizeVariant ?? "normal";
      return token?.textStyle?.[kind]?.[variant]?.size ?? runtime.getBaseTokenFontSize(kind, isCjk, variant);
    }
    function getTitlePageGeometryScale(kind, token, scale, pointSizePt) {
      if (token?.textStyle?.[kind]?.[token?.sizeVariant ?? "normal"]?.size != null) return 1;
      if (!Number.isFinite(pointSizePt)) {
        return scale;
      }
      const pointSizePx = pointSizePt;
      return scale * (pointSizePx / getTitlePageBaseFontSize(kind, token));
    }
    function getTitlePageOuterHeight(kind, token, scale, pointSizePt) {
      const geometryScale = getTitlePageGeometryScale(kind, token, scale, pointSizePt);
      return getTitlePageBaseFontSize(kind, token) * geometryScale;
    }
    function getTitlePageVisibleBlockMetrics(placements, gap, scale, pointSizePt, boundsOptions = null) {
      const rows = /* @__PURE__ */ new Map();
      const useBounds = boundsOptions?.spacing === "bounds";
      const useMetrics = boundsOptions?.spacing === "metrics";
      const metricRatios = useMetrics ? resolveVerticalMetricHeights(
        placements.map((p) => p.token?.content ?? "").join(""),
        boundsOptions.font || runtime.getTokenTextFont("full", "normal"),
        boundsOptions.fontBounds
      ) : null;
      for (let index = 0; index < placements.length; index += 1) {
        const placement = placements[index];
        const outerHeight = getTitlePageOuterHeight(placement.kind, placement.token, scale, pointSizePt);
        let height = outerHeight;
        let boundsMidRatio = null;
        if (useBounds) {
          const variant = placement.token?.sizeVariant ?? "normal";
          const scopedFont = placement.token?.textStyle?.[placement.kind]?.[variant]?.font;
          const fontName = scopedFont || boundsOptions.font || runtime.getTokenTextFont(placement.kind, variant);
          const eff = resolveEffectiveVerticalBounds(
            placement.token?.content ?? "",
            fontName,
            boundsOptions.fontDefinitions,
            boundsOptions.fontBounds
          );
          if (eff) {
            height = outerHeight * eff.heightRatio;
            boundsMidRatio = eff.midRatio;
          }
        } else if (useMetrics && metricRatios && metricRatios[index] != null) {
          height = outerHeight * metricRatios[index];
        }
        const prev = rows.get(placement.row);
        const nextHeight = Math.max(prev?.height ?? 0, height);
        rows.set(placement.row, {
          height: nextHeight,
          boundsMidRatio: boundsMidRatio ?? prev?.boundsMidRatio ?? null
        });
      }
      let offset = 0, minOffset = 0, maxOffset = 0;
      for (const row of [...rows.keys()].sort((a, b) => a - b)) {
        const metrics = rows.get(row);
        metrics.top = offset;
        minOffset = Math.min(minOffset, offset);
        maxOffset = Math.max(maxOffset, offset + metrics.height);
        offset += metrics.height + gap;
      }
      return { rows, minOffset, maxOffset, visualHeight: maxOffset - minOffset };
    }
    function createTitlePageTokenModels(columnLayout, placements, rows, segment = null, fallbackOrigin = null) {
      const halfWidth = columnLayout.width / 2;
      const origin = segment?.origin ?? fallbackOrigin ?? null;
      const line = origin?.line ?? segment?.lineNumber ?? null;
      return placements.map((placement) => {
        const isRightHalf = placement.column === 0;
        const row = rows.get(placement.row);
        return {
          placement,
          kind: placement.kind,
          left: placement.kind === "full" ? columnLayout.x : columnLayout.x + (isRightHalf ? halfWidth : 0),
          top: columnLayout.contentTop + row.top,
          width: placement.kind === "full" ? columnLayout.width : halfWidth,
          height: row.height,
          cellHeight: row.height,
          spacing: columnLayout.spacing ?? "em",
          ...row.boundsMidRatio != null ? { boundsMidRatio: row.boundsMidRatio } : {},
          side: placement.kind === "half" ? isRightHalf ? "right" : "left" : null,
          sizeVariant: placement.token?.sizeVariant ?? "normal",
          annotations: placement.token?.annotations ?? (placement.token?.annotation ? [placement.token.annotation] : []),
          annotation: placement.token?.annotation ?? null,
          textStyle: placement.token?.textStyle,
          scale: columnLayout.size,
          pointSizePt: columnLayout.pointSizePt,
          font: columnLayout.font,
          source: {
            line,
            ...origin?.file ? { file: origin.file } : {},
            ...segment?.paragraphId ? { paragraph: segment.paragraphId } : {},
            token: placement.label
          }
        };
      });
    }
    function layoutTitlePageColumn(columnNode, layoutDirectives, x, width, boxTop, boxHeight, labelStart, fallbackOrigin = null, boundsContext = null) {
      const fontSize = Number.isFinite(layoutDirectives.pointSizePt) ? layoutDirectives.pointSizePt : runtime.getBaseTokenFontSize("full", true) * layoutDirectives.size;
      const gap = fontSize * layoutDirectives.step;
      const rowStep = fontSize + gap;
      const topOffset = layoutDirectives.top * rowStep;
      const bottomOffset = layoutDirectives.bottom * rowStep;
      const usableHeight = boxHeight - topOffset - bottomOffset;
      if (usableHeight < 0) {
        throw createLayoutError("Titlepage column margins leave no usable height.", columnNode?.paragraph ?? columnNode);
      }
      if (!columnNode?.paragraph) {
        return {
          nextLabel: labelStart,
          segmentLayout: null,
          columnLayout: {
            index: columnNode?.index ?? null,
            x,
            width,
            rowStep,
            size: layoutDirectives.size,
            pointSizePt: layoutDirectives.pointSizePt,
            font: layoutDirectives.font,
            valign: layoutDirectives.valign,
            top: layoutDirectives.top,
            bottom: layoutDirectives.bottom,
            contentTop: boxTop + topOffset,
            tokenModels: []
          }
        };
      }
      const segmentLayout = layoutSegmentSliceWithWindow(
        columnNode.paragraph,
        0,
        labelStart,
        2,
        createTitlePageLayoutWindow(columnNode.paragraph.tokens.length + 1)
      );
      if (!segmentLayout.complete) {
        throw createLayoutError("Titlepage column content must fit within one titlepage column.", columnNode.paragraph);
      }
      const visibleBlock = getTitlePageVisibleBlockMetrics(
        segmentLayout.placements,
        gap,
        layoutDirectives.size,
        layoutDirectives.pointSizePt,
        {
          spacing: layoutDirectives.spacing ?? "em",
          font: layoutDirectives.font,
          fontDefinitions: boundsContext?.fontDefinitions,
          fontBounds: boundsContext?.fontBounds
        }
      );
      if (visibleBlock.visualHeight > usableHeight + 1e-3) {
        throw createLayoutError("Titlepage column content exceeds its usable height.", columnNode.paragraph);
      }
      const contentTop = layoutDirectives.valign === "top" ? boxTop + topOffset - visibleBlock.minOffset : layoutDirectives.valign === "bottom" ? boxTop + boxHeight - bottomOffset - visibleBlock.maxOffset : boxTop + topOffset + (usableHeight - visibleBlock.visualHeight) / 2 - visibleBlock.minOffset;
      return {
        nextLabel: segmentLayout.nextLabel,
        segmentLayout: {
          segment: columnNode.paragraph,
          placements: segmentLayout.placements,
          startMajorColumn: 0,
          usedColumns: 2,
          titleColumnIndex: columnNode.index
        },
        columnLayout: {
          index: columnNode.index,
          x,
          width,
          rowStep,
          size: layoutDirectives.size,
          pointSizePt: layoutDirectives.pointSizePt,
          font: layoutDirectives.font,
          valign: layoutDirectives.valign,
          top: layoutDirectives.top,
          bottom: layoutDirectives.bottom,
          contentTop,
          tokenModels: createTitlePageTokenModels({
            x,
            width,
            rowStep,
            size: layoutDirectives.size,
            pointSizePt: layoutDirectives.pointSizePt,
            font: layoutDirectives.font,
            spacing: layoutDirectives.spacing ?? "em",
            contentTop
          }, segmentLayout.placements, visibleBlock.rows, columnNode.paragraph, fallbackOrigin)
        }
      };
    }
    function layoutTitleTopBox(node, width, frameTop, fallbackOrigin = null) {
      if (!node) return null;
      const fontSize = node.pointSizePt !== null ? node.pointSizePt : runtime.getBaseTokenFontSize("full", true) * node.size;
      const height = fontSize + 2 * node.padding;
      const [, topInset] = getBorderStyleInsets(
        runtime.frame.borderGap,
        runtime.frame.borderStyle,
        runtime.frame.outerStrokeWidth,
        runtime.frame.dividerStrokeWidth
      );
      const top = frameTop + topInset - node.bottommargin - height;
      if (top < -runtime.leaf.leafMarginTop) {
        throw createLayoutError("Topbox does not fit above the title frame; increase frame margintop, or reduce its size, padding, or bottommargin.", node);
      }
      const characters = Array.from(node.text);
      const advance = fontSize * (1 + node.step);
      const textWidth = fontSize + (characters.length - 1) * advance;
      if (textWidth + 2 * node.padding > width) {
        throw createLayoutError("Topbox text does not fit horizontally; reduce size, step, or padding.", node);
      }
      const origin = node.origin ?? fallbackOrigin ?? null;
      return { ...node, origin, width, height, top, fontSize, characters, advance, textWidth };
    }
    function createTitlePageModel(titlePageNode, pageIndex, labelStart, boundsContext = null) {
      const pageWidth = runtime.grid.columnCount * runtime.grid.cellWidth;
      const pageHeight = runtime.grid.totalRows * runtime.grid.cellHeight;
      const frameTop = runtime.grid.frameStartRow * runtime.grid.cellHeight;
      const frameHeight = (runtime.grid.totalRows - runtime.grid.frameStartRow) * runtime.grid.cellHeight;
      const contentBox = runtime.getFrameContentBox(frameTop, frameHeight);
      if (contentBox.height <= 0) {
        throw createLayoutError("Frame topgap and bottomgap leave no titlepage content height.", titlePageNode);
      }
      const setup = titlePageNode?.setup ?? createDefaultTitlePageSetup();
      const totalRatio = setup.ratios.reduce((sum, value) => sum + value, 0);
      const columns = [];
      const segments = [];
      let nextLabel = labelStart;
      let currentRight = pageWidth;
      for (let index = 0; index < setup.ratios.length; index += 1) {
        const ratio = setup.ratios[index];
        const width = index === setup.ratios.length - 1 ? currentRight : pageWidth * ratio / totalRatio;
        const x = currentRight - width;
        const columnNode = titlePageNode?.columns?.[index] ?? null;
        const layoutDirectives = setup.columns[index] ?? createDefaultTitlePageSetup().columns[0];
        const columnResult = layoutTitlePageColumn(
          columnNode,
          layoutDirectives,
          x,
          width,
          contentBox.top,
          contentBox.height,
          nextLabel,
          titlePageNode?.origin ?? null,
          boundsContext
        );
        nextLabel = columnResult.nextLabel;
        currentRight = x;
        if (columnResult.segmentLayout) {
          segments.push(columnResult.segmentLayout);
        }
        columns.push({
          ...columnResult.columnLayout,
          showDividerAfter: Boolean(setup.dividers[index])
        });
      }
      return {
        pageIndex,
        pageKind: "title",
        segments,
        borderColumns: [],
        metadataContext: null,
        ...titlePageNode.origin ? { origin: titlePageNode.origin } : {},
        titleLayout: {
          ...setup.dividersOverride ? { dividersOverride: true } : {},
          topBox: layoutTitleTopBox(titlePageNode.topBox, pageWidth, frameTop, titlePageNode?.origin ?? null),
          width: pageWidth,
          height: frameHeight,
          top: frameTop,
          pageHeight,
          columns
        },
        nextLabel
      };
    }
    return {
      createTitlePageModel
    };
  }

  // engine/model/leaf_number.js
  var CHINESE_DIGITS = Object.freeze(["\u96F6", "\u4E00", "\u4E8C", "\u4E09", "\u56DB", "\u4E94", "\u516D", "\u4E03", "\u516B", "\u4E5D"]);
  var CHINESE_UNITS = Object.freeze(["", "\u5341", "\u767E", "\u5343"]);
  function formatChineseLeafNumber(value, mode = "full") {
    const number = Number(value);
    if (!Number.isInteger(number) || number <= 0) {
      return "";
    }
    if (mode === "shorthand") {
      if (number === 20) {
        return "\u5EFF";
      }
      if (number > 20 && number < 30) {
        return `\u5EFF${CHINESE_DIGITS[number - 20]}`;
      }
      if (number === 30) {
        return "\u5345";
      }
      if (number > 30 && number < 40) {
        return `\u5345${CHINESE_DIGITS[number - 30]}`;
      }
    }
    if (number < 10) {
      return CHINESE_DIGITS[number];
    }
    const digits = String(number).split("").map((digit) => Number(digit));
    let output = "";
    let pendingZero = false;
    for (let index = 0; index < digits.length; index += 1) {
      const digit = digits[index];
      const unitIndex = digits.length - index - 1;
      if (digit === 0) {
        pendingZero = output.length > 0;
        continue;
      }
      if (pendingZero) {
        output += CHINESE_DIGITS[0];
        pendingZero = false;
      }
      if (!(digit === 1 && unitIndex === 1 && output.length === 0)) {
        output += CHINESE_DIGITS[digit];
      }
      output += CHINESE_UNITS[unitIndex] ?? "";
    }
    return output;
  }

  // engine/layout/folio.js
  function createFolioHelpers(runtime, { createFullPageBorderColumns, createBlankPageModel, getBorderColumnMetrics }) {
    function buildSimplePageLayout(pageModels) {
      const pageWidth = runtime.grid.columnCount * runtime.grid.cellWidth;
      const pageGapWidth = runtime.grid.cellWidth * 2;
      const height = runtime.grid.totalRows * runtime.grid.cellHeight;
      const totalWidth = pageModels.reduce(
        (sum, _page, index) => sum + pageWidth + (index < pageModels.length - 1 ? pageGapWidth : 0),
        0
      );
      return {
        mode: "simple",
        width: totalWidth,
        height,
        gapWidth: pageGapWidth,
        items: pageModels.map((page, pageIndex) => ({
          type: "page",
          pageIndex,
          width: pageWidth,
          height: page.context ? page.context.grid.totalRows * page.context.grid.cellHeight : height,
          ...page.context ? { context: page.context } : {},
          pageModel: {
            ...page,
            pageIndex,
            pageKind: page.pageKind ?? "normal"
          }
        }))
      };
    }
    function createFolioItem({
      folioIndex,
      leftPageModel,
      rightPageModel,
      pageWidth,
      height,
      gapWidth,
      gapMetrics,
      banxinSetup,
      leafLabel
    }) {
      const groupWidth = pageWidth * 2 + gapWidth;
      const rightPage = {
        ...rightPageModel,
        pageIndex: rightPageModel.pageIndex,
        pageKind: rightPageModel.pageKind ?? "normal",
        width: pageWidth,
        height
      };
      const leftPage = {
        ...leftPageModel,
        pageIndex: leftPageModel.pageIndex,
        pageKind: leftPageModel.pageKind ?? "normal",
        width: pageWidth,
        height
      };
      const resolvedBanxinSetup = resolveBanxinSetupMetadata(
        banxinSetup,
        {
          ...rightPage.metadataContext ?? createInitialDynamicMetadata(),
          leaf: leafLabel
        },
        1
      );
      const groupColumns = sortColumnsLeftToRight([
        ...offsetColumns(leftPage.borderColumns, 0),
        {
          x: pageWidth,
          top: gapMetrics.top,
          width: gapWidth,
          height: gapMetrics.height,
          isGap: true
        },
        ...offsetColumns(rightPage.borderColumns, pageWidth + gapWidth)
      ]);
      return {
        type: "folio",
        folioIndex,
        width: groupWidth,
        height,
        gapWidth,
        banxin: {
          left: pageWidth,
          top: gapMetrics.top,
          width: gapWidth,
          height: gapMetrics.height,
          setup: resolvedBanxinSetup
        },
        leftPage,
        rightPage,
        borderColumns: groupColumns
      };
    }
    function createTitleFolioItem({
      folioIndex,
      rightPageModel,
      pageWidth,
      height,
      gapWidth
    }) {
      return {
        type: "title-folio",
        folioIndex,
        width: pageWidth * 2 + gapWidth,
        height,
        gapWidth,
        leftPageWidth: pageWidth,
        rightPage: {
          ...rightPageModel,
          pageIndex: rightPageModel.pageIndex,
          pageKind: "title",
          width: pageWidth,
          height
        }
      };
    }
    function buildFolioPageLayout(pageModels, borderFromReserveRows = false, banxinSetup = null) {
      let pageWidth = runtime.grid.columnCount * runtime.grid.cellWidth;
      let gapWidth = runtime.frame.fixedBanxinWidth ?? runtime.grid.cellWidth * 2;
      const folioGapWidth = runtime.grid.cellWidth * 4;
      let height = runtime.grid.totalRows * runtime.grid.cellHeight;
      let gapMetrics = getBorderColumnMetrics(borderFromReserveRows);
      const items = [];
      let pageIndex = 0;
      let activeLeafSeries = null;
      let activeLeafNumber = 0;
      const leafFormat = pageModels.find((pageModel) => pageModel.leafFormat)?.leafFormat ?? "full";
      while (pageIndex < pageModels.length) {
        const rightPageModel = pageModels[pageIndex];
        if (rightPageModel.context) {
          runtime.selectContext(rightPageModel.context);
          borderFromReserveRows = rightPageModel.borderFromReserveRows;
          pageWidth = runtime.grid.columnCount * runtime.grid.cellWidth;
          gapWidth = runtime.frame.fixedBanxinWidth;
          height = runtime.grid.totalRows * runtime.grid.cellHeight;
          gapMetrics = getBorderColumnMetrics(false);
        }
        if ((rightPageModel.pageKind ?? "normal") === "title") {
          items.push(createTitleFolioItem({
            folioIndex: items.length,
            rightPageModel,
            pageWidth,
            height,
            gapWidth
          }));
          if (rightPageModel.context) items[items.length - 1].context = rightPageModel.context;
          pageIndex += 1;
          continue;
        }
        const nextPageModel = pageModels[pageIndex + 1];
        const canUseLeftPage = nextPageModel && (nextPageModel.pageKind ?? "normal") !== "title";
        const leftPageModel = canUseLeftPage ? nextPageModel : createBlankPageModel(null, borderFromReserveRows);
        const leafSeriesId = rightPageModel.leafSeriesId ?? 0;
        if (leafSeriesId !== activeLeafSeries) {
          activeLeafSeries = leafSeriesId;
          activeLeafNumber = 0;
        }
        activeLeafNumber += 1;
        items.push(createFolioItem({
          folioIndex: items.length,
          leftPageModel,
          rightPageModel,
          pageWidth,
          height,
          gapWidth,
          gapMetrics,
          banxinSetup: rightPageModel.banxinSetup ?? banxinSetup,
          leafLabel: formatChineseLeafNumber(activeLeafNumber, rightPageModel.leafFormat ?? leafFormat)
        }));
        if (rightPageModel.context) items[items.length - 1].context = rightPageModel.context;
        pageIndex += canUseLeftPage ? 2 : 1;
      }
      const totalWidth = items.reduce((sum, item, index) => sum + item.width + (index < items.length - 1 ? folioGapWidth : 0), 0);
      return {
        mode: "folio",
        width: totalWidth,
        height,
        gapWidth: folioGapWidth,
        items
      };
    }
    return {
      buildSimplePageLayout,
      buildFolioPageLayout
    };
  }

  // engine/layout/meipi.js
  function createMeipiLayoutError(message, lineNumber = null) {
    const error = new Error(message);
    error.name = "LayoutError";
    if (lineNumber != null) {
      error.lineNumber = lineNumber;
    }
    return error;
  }
  function splitMeipiColumns(tokens, maxRows) {
    const columns = [];
    let current = [];
    for (const token of tokens) {
      if (token.type === TOKEN_TYPES.NEWLINE) {
        columns.push(current);
        current = [];
        continue;
      }
      if (token.content == null) continue;
      current.push(token);
      if (current.length >= maxRows) {
        columns.push(current);
        current = [];
      }
    }
    if (current.length || !columns.length) {
      columns.push(current);
    }
    return columns;
  }
  function boxesOverlap(a, b, gap = 0) {
    return a.left < b.right + gap && a.right + gap > b.left && a.top < b.bottom + gap && a.bottom + gap > b.top;
  }
  function layoutPageMeipi(context, pageModel, meipiSetup, meipis, pageWidth) {
    const { grid: G, leaf: L } = context;
    const baseSetup = { ...DEFAULT_MEIPI_SETUP, ...meipiSetup ?? {} };
    const fullFontSize = getBaseTokenFontSize(context, "full", "normal");
    const defaultFont = getTokenTextFont(context, "full");
    const borderColumns = pageModel.borderColumns ?? [];
    const entries = [];
    for (const s of pageModel.segments ?? []) {
      for (const p of s.placements ?? []) {
        const notes = p.token?.meipiNotes;
        if (!notes?.length) continue;
        const full = p.kind === "full";
        const major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
        const box = getPlacementBoxMetrics(context, borderColumns, major, p.row);
        const colLeft = (full ? majorColumnToLeftIndex(context, major) : rightColumnToLeftIndex(context, s.startMajorColumn + p.column)) * G.cellWidth;
        const colWidth = G.cellWidth * (full ? 2 : 1);
        const normalColWidth = G.cellWidth * 2;
        const normalColRightX = (majorColumnToLeftIndex(context, major) + 2) * G.cellWidth;
        const anchorX = colLeft + colWidth / 2;
        const anchorRightX = colLeft + colWidth;
        const anchorTopY = box.top;
        const anchorMidY = box.top + box.height * 0.5;
        const origin = s.segment?.origin ?? null;
        for (const note of notes) {
          entries.push({ note, origin, normalColWidth, normalColRightX, anchorX, anchorRightX, anchorTopY, anchorMidY });
        }
      }
    }
    if (!entries.length) return [];
    const placedBoxes = [];
    const placedBusRuns = [];
    const items = [];
    for (const { note, origin, normalColWidth, normalColRightX, anchorX, anchorRightX, anchorTopY, anchorMidY } of entries) {
      const preset = note.options?.preset ? meipis?.[note.options.preset] : null;
      const cfg = { ...baseSetup, ...preset ?? {}, ...note.options ?? {} };
      const fontSize = cfg.size ?? 0.5 * fullFontSize;
      const font = cfg.font ?? defaultFont;
      const colWidth = G.cellWidth * 2 / cfg.colratio;
      const cellHeight = fontSize * 1.05;
      const columns = splitMeipiColumns(note.tokens, cfg.rows);
      const maxRowsUsed = Math.max(1, ...columns.map((col) => col.length));
      const width = columns.length * colWidth;
      const height = maxRowsUsed * cellHeight;
      let rightX = normalColRightX;
      let leftX = rightX - width;
      if (rightX > pageWidth) {
        rightX = pageWidth;
        leftX = rightX - width;
      }
      if (leftX < 0) {
        leftX = 0;
        rightX = width;
      }
      const outerBorderOffset = (context.frame?.borderGap ?? 0) + (context.frame?.outerStrokeWidth ?? 0);
      const frameTopY = pageModel.borderFromReserveRows ? 0 : (G.frameStartRow ?? 0) * G.cellHeight;
      let yBottom = frameTopY - (outerBorderOffset + cfg.sep);
      let yTop = yBottom - height;
      const currentBox = () => ({ left: leftX, right: rightX, top: yTop, bottom: yBottom });
      if (cfg.overflow === "error") {
        if (placedBoxes.some((b) => boxesOverlap(currentBox(), b, 0))) {
          throw createMeipiLayoutError("Meipi notes overlap in the upper margin.", note.lineNumber);
        }
      } else if (cfg.overflow === "stack") {
        let blocker = placedBoxes.find((b) => boxesOverlap(currentBox(), b, cfg.gap));
        while (blocker) {
          yBottom = blocker.top - cfg.gap;
          yTop = yBottom - height;
          blocker = placedBoxes.find((b) => boxesOverlap(currentBox(), b, cfg.gap));
        }
      } else {
        let blocker = placedBoxes.find((b) => boxesOverlap(currentBox(), b, cfg.gap));
        while (blocker) {
          rightX = blocker.left - cfg.gap;
          leftX = rightX - width;
          blocker = placedBoxes.find((b) => boxesOverlap(currentBox(), b, cfg.gap));
        }
      }
      if (leftX < -1e-6 || rightX > pageWidth + 1e-6) {
        throw createMeipiLayoutError("Meipi overflows horizontal page margin.", note.lineNumber);
      }
      if (yTop < -L.leafMarginTop - 1e-6) {
        throw createMeipiLayoutError("Meipi overflows top margin.", note.lineNumber);
      }
      placedBoxes.push(currentBox());
      const glyphs = [];
      let glyphCharIndex = 0;
      for (let colIdx = 0; colIdx < columns.length; colIdx++) {
        const colCenterX = rightX - (colIdx + 0.5) * colWidth;
        const colTokens = columns[colIdx];
        for (let rowIdx = 0; rowIdx < colTokens.length; rowIdx++) {
          const t2 = colTokens[rowIdx];
          glyphs.push({
            character: t2.content,
            charIndex: glyphCharIndex++,
            trailingMarks: t2.trailingMarks ?? null,
            x: colCenterX,
            y: yTop + (rowIdx + 0.5) * cellHeight,
            annotations: t2.annotations ?? (t2.annotation ? [t2.annotation] : []),
            annotation: t2.annotation ?? null
          });
        }
      }
      let leaderPoints = null;
      if (cfg.leader) {
        const targetX = rightX - 0.5 * colWidth;
        const startX = anchorRightX - Math.max(6, normalColWidth * 0.14);
        const gutterX = anchorRightX - Math.max(2.5, normalColWidth * 0.055);
        const minX = Math.min(gutterX, targetX);
        const maxX = Math.max(gutterX, targetX);
        let lane = 0;
        if (cfg.sep > 0) {
          while (placedBusRuns.some((r) => r.lane === lane && r.minX < maxX && r.maxX > minX)) {
            lane += 1;
          }
        }
        placedBusRuns.push({ lane, minX, maxX });
        const laneOffset = lane * 1.2;
        const busOffset = cfg.sep > 0 ? Math.min(cfg.sep - 1, Math.max(1, cfg.sep * 0.5 + laneOffset)) : 0;
        const busY = frameTopY - (outerBorderOffset + busOffset);
        leaderPoints = [
          [startX, anchorMidY],
          [gutterX, anchorMidY],
          [gutterX, busY],
          [targetX, busY],
          [targetX, yBottom]
        ];
      }
      items.push({
        glyphs,
        font,
        fontSize,
        color: cfg.color,
        colWidth,
        cellHeight,
        box: currentBox(),
        headMark: cfg.mark ?? null,
        headLabel: cfg.label ?? null,
        headX: rightX - 0.5 * colWidth,
        headY: yTop,
        leaderPoints,
        linewidth: cfg.linewidth,
        lineNumber: note.lineNumber,
        origin,
        noteIndex: note.noteIndex ?? null
      });
    }
    return items;
  }

  // engine/layout/sidetext_sidenote.js
  function boxesOverlap2(a, b) {
    return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
  }
  function mergeCutIntervals(intervals) {
    if (!intervals.length) return [];
    const sorted = [...intervals].sort((a, b) => a[0] - b[0]);
    const merged = [[sorted[0][0], sorted[0][1]]];
    for (let i = 1; i < sorted.length; i++) {
      const [s, e] = sorted[i];
      const last = merged[merged.length - 1];
      if (s <= last[1] + 0.5) {
        last[1] = Math.max(last[1], e);
      } else {
        merged.push([s, e]);
      }
    }
    return merged;
  }
  function cutIntersectingDividers(borderColumns, box, padTop = 1.5, padBottom = padTop) {
    if (!borderColumns?.length || !box) return;
    for (let i = 0; i < borderColumns.length; i++) {
      const col = borderColumns[i];
      const dividerX = col.x + col.width;
      const hasRightNeighbor = borderColumns.some((other) => Math.abs(other.x - dividerX) < 1e-6);
      if (!hasRightNeighbor) continue;
      if (box.left < dividerX + 0.5 && box.right > dividerX - 0.5) {
        const existing = col.dividerCutsRight ?? [];
        col.dividerCutsRight = mergeCutIntervals([...existing, [box.top - padTop, box.bottom + padBottom]]);
      }
    }
  }
  function layoutPageSidetext(context, pageModel, sidetextSetup, sidetexts) {
    const { grid: G } = context;
    const baseSetup = { ...DEFAULT_SIDETEXT_SETUP, ...sidetextSetup ?? {} };
    const borderColumns = pageModel.borderColumns ?? [];
    const runs = [];
    let activeRun = null;
    for (const s of pageModel.segments ?? []) {
      for (const p of s.placements ?? []) {
        const st = p.token?.sidetext;
        if (!st) {
          if (activeRun) {
            runs.push(activeRun);
            activeRun = null;
          }
          continue;
        }
        const full = p.kind === "full";
        const major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
        const colKey = `${major}:${p.kind}:${full ? 0 : p.column % 2}`;
        const box = getPlacementBoxMetrics(context, borderColumns, major, p.row);
        const colLeft = (full ? majorColumnToLeftIndex(context, major) : rightColumnToLeftIndex(context, s.startMajorColumn + p.column)) * G.cellWidth;
        const colWidth = G.cellWidth * (full ? 2 : 1);
        if (activeRun && activeRun.id === st.id && activeRun.colKey === colKey) {
          activeRun.bottom = Math.max(activeRun.bottom, box.top + box.height);
        } else {
          if (activeRun) runs.push(activeRun);
          activeRun = {
            id: st.id,
            noteIndex: st.noteIndex ?? null,
            origin: s.segment?.origin ?? null,
            colKey,
            options: st.options,
            lineNumber: st.lineNumber,
            full,
            colLeft,
            colWidth,
            top: box.top,
            bottom: box.top + box.height
          };
        }
      }
      if (activeRun) {
        runs.push(activeRun);
        activeRun = null;
      }
    }
    if (!runs.length) return [];
    const items = [];
    for (const run of runs) {
      const preset = run.options?.preset ? sidetexts?.[run.options.preset] : null;
      const cfg = { ...baseSetup, ...preset ?? {}, ...run.options ?? {} };
      const kind = run.full ? "full" : "half";
      const baseSize = getBaseTokenFontSize(context, kind, "normal");
      const fontSize = cfg.size ?? 0.35 * baseSize;
      const font = cfg.font ?? getTokenTextFont(context, kind);
      const glossColWidth = G.cellWidth * 2 / cfg.rowratio;
      const step = fontSize * 1.05;
      const addSide = (rawText, side) => {
        if (!rawText) return;
        const chars = Array.from(rawText).filter((ch) => !/\s/u.test(ch));
        if (!chars.length) return;
        const totalH = chars.length * step;
        const baseH = run.bottom - run.top;
        let startY = run.top + (baseH - totalH) / 2;
        if (cfg.align === "top") startY = run.top;
        else if (cfg.align === "bottom") startY = run.bottom - totalH;
        const xRatio = side === "right" ? cfg.rightx : cfg.leftx;
        const centerX = run.colLeft + run.colWidth * xRatio;
        const box = {
          left: centerX - glossColWidth / 2,
          right: centerX + glossColWidth / 2,
          top: startY,
          bottom: startY + totalH
        };
        cutIntersectingDividers(borderColumns, box);
        items.push({
          side,
          glyphs: chars.map((ch, i) => ({
            character: ch,
            charIndex: i,
            x: centerX,
            y: startY + (i + 0.5) * step
          })),
          font,
          fontSize,
          color: cfg.color,
          colWidth: glossColWidth,
          cellHeight: step,
          box,
          lineNumber: run.lineNumber,
          origin: run.origin ?? null,
          noteIndex: run.noteIndex ?? null
        });
      };
      addSide(cfg.right, "right");
      addSide(cfg.left, "left");
    }
    return items;
  }
  function layoutPageSidenotes(context, pageModel, sidenoteSetup, sidenotes, warnings = []) {
    const { grid: G } = context;
    const baseSetup = { ...DEFAULT_SIDENOTE_SETUP, ...sidenoteSetup ?? {} };
    const fullFontSize = getBaseTokenFontSize(context, "full", "normal");
    const defaultFont = getTokenTextFont(context, "full");
    const borderColumns = pageModel.borderColumns ?? [];
    const frameTopY = pageModel.borderFromReserveRows ? 0 : (G.frameStartRow ?? 0) * G.cellHeight;
    const frameBottomY = G.totalRows * G.cellHeight;
    const entries = [];
    for (const s of pageModel.segments ?? []) {
      for (const p of s.placements ?? []) {
        const notes = p.token?.sidenotes;
        if (!notes?.length) continue;
        const full = p.kind === "full";
        const major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
        const box = getPlacementBoxMetrics(context, borderColumns, major, p.row);
        const majorColLeft = majorColumnToLeftIndex(context, major) * G.cellWidth;
        const majorColWidth = G.cellWidth * 2;
        const origin = s.segment?.origin ?? null;
        for (const note of notes) {
          entries.push({ note, origin, majorColLeft, majorColWidth, anchorTopY: box.top });
        }
      }
    }
    if (!entries.length) return [];
    const placedBoxes = [];
    const items = [];
    for (const { note, origin, majorColLeft, majorColWidth, anchorTopY } of entries) {
      const preset = note.options?.preset ? sidenotes?.[note.options.preset] : null;
      const cfg = { ...baseSetup, ...preset ?? {}, ...note.options ?? {} };
      const fontSize = cfg.size ?? 0.45 * fullFontSize;
      const font = cfg.font ?? defaultFont;
      const colWidth = G.cellWidth * 2 / cfg.rowratio;
      const cellHeight = fontSize * 1.08;
      const minY = frameTopY + cfg.paddingtop;
      const maxY = Math.max(minY + cellHeight, frameBottomY - cfg.paddingbottom);
      const firstColCenterX = majorColLeft + majorColWidth * cfg.rightx;
      let effectiveStartY = Math.max(minY, anchorTopY);
      if (cfg.collision === "shift") {
        for (const b of placedBoxes) {
          if (Math.abs((b.left + b.right) / 2 - firstColCenterX) < colWidth * 0.5 && effectiveStartY < b.bottom) {
            effectiveStartY = b.bottom;
          }
        }
      }
      const columns = [];
      let currentCol = { startY: effectiveStartY, tokens: [] };
      let cursorY = currentCol.startY;
      for (const t2 of note.tokens) {
        if (t2.type === TOKEN_TYPES.NEWLINE) {
          columns.push(currentCol);
          currentCol = { startY: minY, tokens: [] };
          cursorY = minY;
          continue;
        }
        if (t2.content == null) continue;
        if (cursorY + cellHeight > maxY + 1e-6 && currentCol.tokens.length > 0) {
          columns.push(currentCol);
          currentCol = { startY: minY, tokens: [] };
          cursorY = minY;
        }
        currentCol.tokens.push(t2);
        cursorY += cellHeight;
      }
      if (currentCol.tokens.length || !columns.length) {
        columns.push(currentCol);
      }
      const computeBounds = (anchorCenterX) => {
        let left2 = Infinity;
        let right = -Infinity;
        let top = Infinity;
        let bottom = -Infinity;
        const colBoxes = [];
        for (let i = 0; i < columns.length; i++) {
          const cx = anchorCenterX - i * majorColWidth;
          const cLeft = cx - colWidth / 2;
          const cRight = cx + colWidth / 2;
          const cTop = columns[i].startY;
          const cBottom = cTop + Math.max(1, columns[i].tokens.length) * cellHeight;
          left2 = Math.min(left2, cLeft);
          right = Math.max(right, cRight);
          top = Math.min(top, cTop);
          bottom = Math.max(bottom, cBottom);
          colBoxes.push({ left: cLeft, right: cRight, top: cTop, bottom: cBottom, cx });
        }
        return { box: { left: left2, right, top, bottom }, colBoxes };
      };
      const resolved = computeBounds(firstColCenterX);
      if (cfg.collision === "warn") {
        if (placedBoxes.some((b) => boxesOverlap2(resolved.box, b))) {
          warnings.push({
            source: "sidenote",
            message: "Dense adjacent sidenotes overlap.",
            lineNumber: note.lineNumber
          });
        }
      }
      placedBoxes.push(resolved.box);
      const glyphs = [];
      let glyphCharIndex = 0;
      for (let i = 0; i < columns.length; i++) {
        const col = columns[i];
        const cb = resolved.colBoxes[i];
        const lastToken = col.tokens[col.tokens.length - 1];
        const hasTrailing = Boolean(lastToken?.trailingMarks?.length);
        cutIntersectingDividers(borderColumns, cb, 1.5, hasTrailing ? 2.5 : 1.5);
        for (let r = 0; r < col.tokens.length; r++) {
          const t2 = col.tokens[r];
          glyphs.push({
            character: t2.content,
            charIndex: glyphCharIndex++,
            trailingMarks: t2.trailingMarks ?? null,
            x: cb.cx,
            y: cb.top + (r + 0.5) * cellHeight,
            annotations: t2.annotations ?? (t2.annotation ? [t2.annotation] : [])
          });
        }
      }
      items.push({
        glyphs,
        font,
        fontSize,
        color: cfg.color,
        colWidth,
        cellHeight,
        box: resolved.box,
        lineNumber: note.lineNumber,
        origin,
        noteIndex: note.noteIndex ?? null
      });
    }
    return items;
  }

  // engine/layout/layout.js
  function layoutDocument(documentModel, pageMode, options = {}) {
    const seed = createLayoutContext(options.context);
    return createLayoutEngine(seed)(compileHierarchy(documentModel), pageMode, options);
  }
  function createLayoutEngine(seed) {
    let context = seed;
    let nextImageGroup = 0;
    let { grid: GRID_CONFIG, leaf: LAYOUT_CONFIG, frame: FRAME_STYLE_CONFIG } = context;
    const selectContext = (next) => {
      context = next;
      ({ grid: GRID_CONFIG, leaf: LAYOUT_CONFIG, frame: FRAME_STYLE_CONFIG } = next);
    };
    const getBaseTokenFontSize2 = (...args) => getBaseTokenFontSize(context, ...args);
    const getTokenTextFont2 = (...args) => getTokenTextFont(context, ...args);
    const getFrameContentBox2 = (...args) => getFrameContentBox(context, ...args);
    const majorColumnToLeftIndex2 = (...args) => majorColumnToLeftIndex(context, ...args);
    const runtime = {
      get context() {
        return context;
      },
      get grid() {
        return GRID_CONFIG;
      },
      get leaf() {
        return LAYOUT_CONFIG;
      },
      get frame() {
        return FRAME_STYLE_CONFIG;
      },
      selectContext,
      getBaseTokenFontSize: getBaseTokenFontSize2,
      getTokenTextFont: getTokenTextFont2,
      getFrameContentBox: getFrameContentBox2,
      majorColumnToLeftIndex: majorColumnToLeftIndex2
    };
    const {
      createLayoutError,
      getBorderColumnMetrics,
      getDefaultBodyColumnHeight,
      getDefaultBodyBottomRowExclusive,
      createOccupancy,
      collectMajorColumnRows,
      getColumnTopRow,
      findNextFullSlot,
      findFirstMajorColumnWithFreeCells,
      createSegmentLayoutContext,
      noteUsedColumn,
      placeFull,
      placeHalf,
      placeAnchoredHalf,
      getHalfRunVariant,
      areSameHalfRunType,
      consumeTrailingHalfRun,
      sealMajorColumn,
      placeHalfRun
    } = createPlacementHelpers(runtime);
    function getSegmentLayoutWindow(segment, tokenStartIndex) {
      const directives = segment.directives ?? {};
      const topIndent = Number.isInteger(directives.topIndent) ? directives.topIndent : 0;
      const bottomIndent = Number.isInteger(directives.bottomIndent) ? directives.bottomIndent : 0;
      const rightAlign = Boolean(directives.rightAlign);
      const baseTopRow = GRID_CONFIG.normalStartRow + topIndent;
      const firstIndent = Number.isInteger(directives.firstIndent) ? directives.firstIndent : 0;
      const hangingAdd = directives.hangingAdd ?? 0;
      const continuationTopRow = baseTopRow + hangingAdd;
      const baseBottomRow = GRID_CONFIG.totalRows - 1 - bottomIndent;
      const pushUp = tokenStartIndex === 0 ? segment.pushUp ?? 0 : 0;
      const firstMajorColumnTopRow = tokenStartIndex === 0 ? baseTopRow + firstIndent - pushUp : continuationTopRow;
      if (bottomIndent < 0) {
        throw createLayoutError("bottom must be non-negative.", segment);
      }
      if (baseTopRow < 0) {
        throw createLayoutError("top exceeds the reserved rows.", segment);
      }
      if (baseTopRow > baseBottomRow || continuationTopRow > baseBottomRow || firstMajorColumnTopRow > baseBottomRow) {
        throw createLayoutError("The usable row window is empty.", segment);
      }
      if (firstMajorColumnTopRow < 0) {
        throw createLayoutError("top and \\pushup exceed the reserved rows.", segment);
      }
      return {
        defaultTopRow: continuationTopRow,
        firstMajorColumnTopRow,
        rowLimitExclusive: baseBottomRow + 1,
        baseBottomRow,
        rightAlign
      };
    }
    function layoutSegmentSliceWithWindow(segment, tokenStartIndex, labelStart, availableColumns, layoutWindow) {
      const effectiveAvailableColumns = layoutWindow.rightAlign ? Math.min(2, availableColumns) : availableColumns;
      const context2 = createSegmentLayoutContext(segment, labelStart, effectiveAvailableColumns, layoutWindow);
      let index = tokenStartIndex;
      while (index < segment.tokens.length) {
        const token = segment.tokens[index];
        if (token.type === TOKEN_TYPES.NEWLINE) {
          const nextAfterPlacedContent = context2.maxUsedColumn >= 0 ? (Math.floor(context2.maxUsedColumn / 2) + 1) * 2 : 0;
          context2.minimumMajorColumn = Math.min(
            context2.availableColumns,
            Math.max(context2.minimumMajorColumn + 2, nextAfterPlacedContent)
          );
          index += 1;
          continue;
        }
        if (token.type === TOKEN_TYPES.FULL || token.type === TOKEN_TYPES.ANCHOR_RIGHT || token.type === TOKEN_TYPES.ANCHOR_LEFT) {
          const slot = findNextFullSlot(
            context2.occupancy,
            effectiveAvailableColumns,
            context2.firstMajorColumnTopRow,
            context2.defaultTopRow,
            context2.rowLimitExclusive,
            context2.minimumMajorColumn
          );
          if (!slot) {
            break;
          }
          if (token.type === TOKEN_TYPES.FULL) {
            placeFull(context2, slot.majorColumn, slot.row, token);
          } else {
            const side = token.type === TOKEN_TYPES.ANCHOR_RIGHT ? "right" : "left";
            placeAnchoredHalf(context2, slot.majorColumn, slot.row, side, token);
          }
          const trailingHalfRun = consumeTrailingHalfRun(segment.tokens, index + 1);
          const placedHalfCount2 = trailingHalfRun.length ? placeHalfRun(context2, slot.majorColumn, slot.row + 1, trailingHalfRun) : 0;
          index += 1 + placedHalfCount2;
          if (placedHalfCount2 < trailingHalfRun.length) {
            break;
          }
          continue;
        }
        if (token.type !== TOKEN_TYPES.HALF) {
          index += 1;
          continue;
        }
        const leadingHalfRun = consumeTrailingHalfRun(segment.tokens, index);
        const majorColumn = findFirstMajorColumnWithFreeCells(
          context2.occupancy,
          effectiveAvailableColumns,
          context2.firstMajorColumnTopRow,
          context2.defaultTopRow,
          context2.rowLimitExclusive,
          context2.minimumMajorColumn
        );
        if (majorColumn === null) {
          break;
        }
        const placedHalfCount = placeHalfRun(
          context2,
          majorColumn,
          getColumnTopRow(context2.firstMajorColumnTopRow, context2.defaultTopRow, majorColumn),
          leadingHalfRun
        );
        if (!placedHalfCount) {
          break;
        }
        index += placedHalfCount;
        if (placedHalfCount < leadingHalfRun.length) {
          break;
        }
      }
      if (context2.rightAlign) {
        if (index < segment.tokens.length) {
          throw createLayoutError("Right-aligned paragraph must fit within one majorcolumn.", segment);
        }
        if (context2.maxUsedColumn > 1) {
          throw createLayoutError("Right-aligned paragraph must fit within one majorcolumn.", segment);
        }
        if (context2.placements.length) {
          const maxOccupiedRow = Math.max(...context2.placements.map((placement) => placement.row));
          const rowDelta = context2.baseBottomRow - maxOccupiedRow;
          for (const placement of context2.placements) {
            placement.row += rowDelta;
          }
        }
      }
      const usedColumns = context2.maxUsedColumn >= 0 ? (Math.floor(context2.maxUsedColumn / 2) + 1) * 2 : 0;
      const advanceColumns = Math.max(usedColumns, context2.minimumMajorColumn);
      return {
        placements: context2.placements,
        nextLabel: context2.nextLabel,
        usedColumns,
        advanceColumns,
        firstMajorColumnTopRow: context2.firstMajorColumnTopRow,
        defaultTopRow: context2.defaultTopRow,
        rowLimitExclusive: context2.rowLimitExclusive,
        nextTokenIndex: index,
        complete: index >= segment.tokens.length
      };
    }
    function layoutSegmentSlice(segment, tokenStartIndex, labelStart, availableColumns) {
      return layoutSegmentSliceWithWindow(
        segment,
        tokenStartIndex,
        labelStart,
        availableColumns,
        getSegmentLayoutWindow(segment, tokenStartIndex)
      );
    }
    function makeBorderColumn(pageMajorColumn, top, height) {
      return {
        pageMajorColumn,
        x: majorColumnToLeftIndex2(pageMajorColumn) * GRID_CONFIG.cellWidth,
        top,
        width: GRID_CONFIG.cellWidth * 2,
        height
      };
    }
    function createLocalBorderColumns(startMajorColumn, usedColumns, firstMajorColumnTopRow, defaultTopRow, borderFromReserveRows = false) {
      const columns = [];
      const uniformMetrics = getBorderColumnMetrics(true);
      for (let localMajorColumn = 0; localMajorColumn < usedColumns; localMajorColumn += 2) {
        const placementTopRow = getColumnTopRow(firstMajorColumnTopRow, defaultTopRow, localMajorColumn);
        const topRow = borderFromReserveRows ? uniformMetrics.topRow : Math.min(GRID_CONFIG.frameStartRow, placementTopRow);
        const bottomRow = borderFromReserveRows ? GRID_CONFIG.totalRows : getDefaultBodyBottomRowExclusive();
        columns.push(makeBorderColumn(startMajorColumn + localMajorColumn, topRow * GRID_CONFIG.cellHeight, (bottomRow - topRow) * GRID_CONFIG.cellHeight));
      }
      return columns;
    }
    function createFullPageBorderColumns(usedBorderColumns, borderFromReserveRows = false) {
      const metrics = getBorderColumnMetrics(borderFromReserveRows);
      const filtered = borderFromReserveRows ? usedBorderColumns.filter((c) => c.imageGroup) : usedBorderColumns;
      const byCol = new Map(filtered.map((c) => [c.pageMajorColumn, c]));
      return Array.from({ length: GRID_CONFIG.columnCount / 2 }, (_, i) => i * 2).map((col) => byCol.get(col) ?? makeBorderColumn(col, metrics.top, metrics.height));
    }
    function layoutPage(documentModel, cursor, labelStart, borderFromReserveRows = false, metadataContext = null, pageRole = "single") {
      let nextLabel = labelStart;
      let startMajorColumn = 0;
      let segmentIndex = cursor.segmentIndex;
      let tokenIndex = cursor.tokenIndex;
      const segments = [];
      const borderColumns = [];
      while (segmentIndex < documentModel.segments.length && startMajorColumn < GRID_CONFIG.columnCount) {
        const segment = documentModel.segments[segmentIndex];
        if (segment.type === "TitlePage") {
          break;
        }
        if (segment.type === "Juan") {
          break;
        }
        if (segment.type === "FlowBreak") {
          if (segment.breakKind === "folio") {
            break;
          }
          if (segment.breakKind === "page") {
            segmentIndex += 1;
            tokenIndex = 0;
            if (segment.soft && startMajorColumn === 0 && !segments.length) {
              continue;
            }
            break;
          }
          if (segment.breakKind === "lastcol") {
            segmentIndex += 1;
            tokenIndex = 0;
            if (pageRole === "right") {
              break;
            }
            startMajorColumn = Math.max(startMajorColumn, GRID_CONFIG.columnCount - 2);
            continue;
          }
          segmentIndex += 1;
          continue;
        }
        if (!segments.length && segment.hierarchyContext) metadataContext = segment.hierarchyContext;
        if (segment.type === "Attributions") {
          const columns = segment.entries.length * 2;
          if (segment.entries.length > GRID_CONFIG.majorColumnCount) {
            throw createLayoutError(`Attributions block requires ${segment.entries.length} columns, exceeding page capacity (${GRID_CONFIG.majorColumnCount}).`, segment.lineNumber);
          }
          if (columns > GRID_CONFIG.columnCount - startMajorColumn) break;
          const localCols = createLocalBorderColumns(
            startMajorColumn,
            columns,
            GRID_CONFIG.normalStartRow,
            GRID_CONFIG.normalStartRow,
            borderFromReserveRows
          );
          const { placements: attrPlacements, cutsByMajorCol } = layoutAttributions(context, segment, startMajorColumn, localCols);
          for (const col of localCols) {
            const cuts = cutsByMajorCol.get(col.pageMajorColumn);
            if (cuts?.length) col.dividerCutsRight = cuts;
          }
          borderColumns.push(...localCols);
          segments.push({ segment, startMajorColumn, placements: [], usedColumns: columns, attributions: attrPlacements });
          startMajorColumn += columns;
          segmentIndex++;
          tokenIndex = 0;
          continue;
        }
        if (segment.type === "Image") {
          const image = fitColumnImage(context, segment, startMajorColumn);
          const columns = segment.cols * 2;
          if (columns > GRID_CONFIG.columnCount - startMajorColumn) break;
          const imageGroup = `image-${nextImageGroup++}`;
          segments.push({ segment, startMajorColumn, placements: [], usedColumns: columns, image });
          borderColumns.push(...createLocalBorderColumns(
            startMajorColumn,
            columns,
            GRID_CONFIG.normalStartRow,
            GRID_CONFIG.normalStartRow,
            borderFromReserveRows
          ).map((column) => ({ ...column, imageGroup })));
          startMajorColumn += columns;
          segmentIndex++;
          tokenIndex = 0;
          continue;
        }
        if (segment.headingGroup && tokenIndex === 0 && documentModel.segments[segmentIndex - 1]?.headingGroup !== segment.headingGroup) {
          let available = GRID_CONFIG.columnCount - startMajorColumn, fits = true, label = nextLabel;
          for (let j = segmentIndex; j < documentModel.segments.length && documentModel.segments[j].headingGroup === segment.headingGroup; j++) {
            const trial = layoutSegmentSlice(documentModel.segments[j], 0, label, available);
            if (!trial.complete) {
              fits = false;
              break;
            }
            available -= trial.advanceColumns;
            label = trial.nextLabel;
          }
          if (!fits) {
            if (startMajorColumn === 0) throw createLayoutError("Heading/opening must fit on its opening half-page.", segment);
            break;
          }
        }
        const forcedLastColumn = Boolean(segment.forceLastColumn);
        if (forcedLastColumn) {
          startMajorColumn = Math.max(startMajorColumn, GRID_CONFIG.columnCount - 2);
        }
        const availableColumns = forcedLastColumn ? 2 : GRID_CONFIG.columnCount - startMajorColumn;
        const segmentLayout = layoutSegmentSlice(segment, tokenIndex, nextLabel, availableColumns);
        if (!segmentLayout.placements.length && !segmentLayout.advanceColumns) {
          break;
        }
        if (forcedLastColumn && !segmentLayout.complete) {
          throw createLayoutError("Content after \\lastcol must fit within the final majorcolumn.", segment);
        }
        if (segmentLayout.placements.length && segmentLayout.usedColumns) {
          segments.push({
            segment,
            startMajorColumn,
            placements: segmentLayout.placements,
            usedColumns: segmentLayout.usedColumns,
            firstMajorColumnTopRow: segmentLayout.firstMajorColumnTopRow,
            defaultTopRow: segmentLayout.defaultTopRow
          });
          borderColumns.push(...createLocalBorderColumns(
            startMajorColumn,
            segmentLayout.usedColumns,
            segmentLayout.firstMajorColumnTopRow,
            segmentLayout.defaultTopRow,
            borderFromReserveRows
          ));
        }
        nextLabel = segmentLayout.nextLabel;
        startMajorColumn += segmentLayout.advanceColumns;
        if (segmentLayout.complete) {
          segmentIndex += 1;
          tokenIndex = 0;
        } else {
          tokenIndex = segmentLayout.nextTokenIndex;
          break;
        }
      }
      return {
        segments,
        borderColumns: createFullPageBorderColumns(borderColumns, borderFromReserveRows),
        nextCursor: { segmentIndex, tokenIndex },
        nextLabel,
        metadataContext
      };
    }
    function createBlankPageModel(pageIndex, borderFromReserveRows = false, pageKind = "normal", metadataContext = null) {
      return {
        pageIndex,
        pageKind,
        segments: [],
        borderColumns: createFullPageBorderColumns([], borderFromReserveRows),
        metadataContext
      };
    }
    const { createTitlePageModel } = createTitlePageHelpers(runtime, {
      createLayoutError,
      layoutSegmentSliceWithWindow
    });
    const { buildSimplePageLayout, buildFolioPageLayout } = createFolioHelpers(runtime, {
      createFullPageBorderColumns,
      createBlankPageModel,
      getBorderColumnMetrics
    });
    function layoutDocumentInternal(documentModel, pageMode, options = {}) {
      const initial = resolveLayoutContext(documentModel, null, pageMode, seed);
      selectContext(initial.context);
      if (initial) pageMode = initial.mode;
      let banxinSetup = documentModel.banxinSetup ?? null;
      if (banxinSetup) {
        banxinSetup = {
          ...banxinSetup,
          ...documentModel.fishtailStyles ? { fishtailStyles: documentModel.fishtailStyles } : {},
          text: Object.fromEntries(["full", "half"].map((kind) => [kind, {
            font: getTokenTextFont2(kind),
            size: getBaseTokenFontSize2(kind, true),
            ...banxinSetup.text?.[kind]
          }]))
        };
      }
      let borderFromReserveRows = documentModel.layoutSetup ? initial.borderFromReserveRows : Boolean(options.borderFromReserveRows);
      const pageFrameHeight = borderFromReserveRows ? GRID_CONFIG.totalRows * GRID_CONFIG.cellHeight : (GRID_CONFIG.totalRows - GRID_CONFIG.frameStartRow) * GRID_CONFIG.cellHeight;
      const pageContentBox = getFrameContentBox2(
        borderFromReserveRows ? 0 : GRID_CONFIG.frameStartRow * GRID_CONFIG.cellHeight,
        pageFrameHeight
      );
      if (pageContentBox.height <= 0) {
        throw createLayoutError("Frame topgap and bottomgap leave no page content height.");
      }
      const defaultBanxinText = structuredClone(banxinSetup?.text);
      let activeBanxinSetup = banxinSetup;
      const pageModels = [];
      const warnings = [];
      let cursor = { segmentIndex: 0, tokenIndex: 0 };
      let nextLabel = 1;
      let hasOpenRightPage = false;
      let activeMetadata = createInitialDynamicMetadata2(documentModel?.metadata ?? {});
      let activeLeafSeriesId = 0;
      let leafFormat = initial.leafFormat;
      function getCurrentPageRole() {
        if (pageMode !== "folio") {
          return "single";
        }
        return hasOpenRightPage ? "left" : "right";
      }
      function appendPageModel(pageModel) {
        pageModel.banxinSetup = activeBanxinSetup;
        pageModel.context = context;
        pageModel.borderFromReserveRows = borderFromReserveRows;
        if ((pageModel.pageKind ?? "normal") !== "title" && pageModel.segments?.length) {
          const pageWidth = GRID_CONFIG.columnCount * GRID_CONFIG.cellWidth;
          pageModel.meipiItems = layoutPageMeipi(context, pageModel, documentModel.meipiSetup, documentModel.meipis, pageWidth);
          pageModel.sidetextItems = layoutPageSidetext(context, pageModel, documentModel.sidetextSetup, documentModel.sidetexts);
          pageModel.sidenoteItems = layoutPageSidenotes(context, pageModel, documentModel.sidenoteSetup, documentModel.sidenotes, warnings);
        }
        pageModels.push(pageModel);
        if ((pageModel.pageKind ?? "normal") === "title") {
          hasOpenRightPage = false;
          return;
        }
        hasOpenRightPage = pageMode !== "folio" ? false : !hasOpenRightPage;
      }
      while (cursor.segmentIndex < documentModel.segments.length) {
        const currentSegment = documentModel.segments[cursor.segmentIndex];
        if (currentSegment?.type === "Juan") {
          if (hasOpenRightPage) {
            appendPageModel({
              ...createBlankPageModel(pageModels.length, borderFromReserveRows, "normal", activeMetadata),
              leafFormat
            });
          }
          {
            const selected = resolveLayoutContext(documentModel, currentSegment.layoutName, pageMode, seed);
            selectContext(selected.context);
            borderFromReserveRows = selected.borderFromReserveRows;
            leafFormat = selected.leafFormat;
          }
          activeMetadata = currentSegment.metadataOverride ?? createJuanMetadataContext(
            documentModel?.metadata ?? {},
            currentSegment.abbreviation,
            currentSegment.fullName
          );
          if (currentSegment.resetleaf !== false) activeLeafSeriesId += 1;
          if (currentSegment.hierarchyBoundary) {
            activeBanxinSetup = currentSegment.banxinOverride;
            if (activeBanxinSetup) activeBanxinSetup = { ...activeBanxinSetup, text: Object.fromEntries(["full", "half"].map((kind) => [kind, { ...defaultBanxinText?.[kind], ...activeBanxinSetup.text?.[kind] }])) };
          }
          const juanDocumentModel = {
            segments: [
              currentSegment.headingParagraph,
              ...documentModel.segments.slice(cursor.segmentIndex + 1)
            ]
          };
          const juanPageModel = layoutPage(
            juanDocumentModel,
            { segmentIndex: 0, tokenIndex: 0 },
            nextLabel,
            borderFromReserveRows,
            activeMetadata,
            getCurrentPageRole()
          );
          if (!juanPageModel.segments.length) {
            throw createLayoutError("Juan opening page has no renderable content.", currentSegment);
          }
          if (juanPageModel.nextCursor.segmentIndex < (currentSegment.requiredOpeningCount ?? 1)) {
            throw createLayoutError("Juan heading must fit on its opening page.", currentSegment);
          }
          appendPageModel({
            ...juanPageModel,
            pageIndex: pageModels.length,
            pageKind: "normal",
            leafSeriesId: activeLeafSeriesId,
            leafFormat
          });
          cursor = {
            segmentIndex: cursor.segmentIndex + juanPageModel.nextCursor.segmentIndex,
            tokenIndex: juanPageModel.nextCursor.tokenIndex
          };
          nextLabel = juanPageModel.nextLabel;
          continue;
        }
        if (currentSegment?.type === "TitlePage") {
          const titlePageModel = createTitlePageModel(
            currentSegment,
            pageModels.length,
            nextLabel,
            { fontBounds: options.fontBounds ?? null, fontDefinitions: documentModel.fontSetup ?? null }
          );
          appendPageModel(titlePageModel);
          nextLabel = titlePageModel.nextLabel;
          cursor = { segmentIndex: cursor.segmentIndex + 1, tokenIndex: 0 };
          continue;
        }
        if (currentSegment?.type === "FlowBreak" && currentSegment.breakKind === "folio") {
          if (hasOpenRightPage) {
            appendPageModel({
              ...createBlankPageModel(pageModels.length, borderFromReserveRows, "normal", activeMetadata),
              leafFormat
            });
          }
          cursor = { segmentIndex: cursor.segmentIndex + 1, tokenIndex: 0 };
          continue;
        }
        if (currentSegment?.type === "FlowBreak" && currentSegment.breakKind === "page") {
          if (!currentSegment.soft) {
            appendPageModel({
              ...createBlankPageModel(pageModels.length, borderFromReserveRows, "normal", activeMetadata),
              leafFormat
            });
          }
          cursor = { segmentIndex: cursor.segmentIndex + 1, tokenIndex: 0 };
          continue;
        }
        activeMetadata = currentSegment.hierarchyContext ?? activeMetadata;
        const pageModel = layoutPage(
          documentModel,
          cursor,
          nextLabel,
          borderFromReserveRows,
          activeMetadata,
          getCurrentPageRole()
        );
        const madeProgress = pageModel.nextCursor.segmentIndex !== cursor.segmentIndex || pageModel.nextCursor.tokenIndex !== cursor.tokenIndex;
        if (!pageModel.segments.length && !madeProgress) {
          break;
        }
        appendPageModel({
          ...pageModel,
          pageIndex: pageModels.length,
          pageKind: "normal",
          leafSeriesId: activeLeafSeriesId,
          leafFormat
        });
        cursor = pageModel.nextCursor;
        nextLabel = pageModel.nextLabel;
      }
      const pageLayout = pageMode === "folio" ? buildFolioPageLayout(pageModels, borderFromReserveRows, banxinSetup) : buildSimplePageLayout(pageModels);
      let visibleItems = filterItemsByPreviewFile(pageLayout.items, options.previewFile);
      return {
        documentModel,
        context: initial.context,
        mode: pageLayout.mode,
        pageMode,
        items: visibleItems,
        gapWidth: pageLayout.gapWidth,
        width: pageLayout.width,
        height: pageLayout.height,
        fontBounds: options.fontBounds ?? null,
        fontDefinitions: documentModel.fontSetup ?? null,
        warnings
      };
    }
    return layoutDocumentInternal;
  }
  function filterItemsByPreviewFile(items, previewFile) {
    if (!previewFile) return items;
    const touches = (value, seen = /* @__PURE__ */ new Set()) => {
      if (!value || typeof value !== "object" || seen.has(value)) return false;
      seen.add(value);
      if (value.origin?.file === previewFile || value.origins?.some((o) => o.file === previewFile)) return true;
      return Object.values(value).some((v) => Array.isArray(v) ? v.some((x) => touches(x, seen)) : touches(v, seen));
    };
    const visibleItems = items.filter((item) => touches(item));
    if (!visibleItems.length) throw new Error(`No rendered leaves belong to "${previewFile}".`);
    return visibleItems;
  }

  // engine/scene/source_sync.js
  function multiplyAffine(m1, m2) {
    const [a1, b1, c1, d1, tx1, ty1] = m1;
    const [a2, b2, c2, d2, tx2, ty2] = m2;
    return [
      a1 * a2 + c1 * b2,
      b1 * a2 + d1 * b2,
      a1 * c2 + c1 * d2,
      b1 * c2 + d1 * d2,
      a1 * tx2 + c1 * ty2 + tx1,
      b1 * tx2 + d1 * ty2 + ty1
    ];
  }
  function applyAffine(matrix, x, y) {
    const [a, b, c, d, tx, ty] = matrix;
    return [a * x + c * y + tx, b * x + d * y + ty];
  }
  function collectSceneTextGeometry(scene) {
    if (!scene?.pages) return [];
    const items = [];
    scene.pages.forEach((page, pageIndex) => {
      const visit = (nodes, matrix) => {
        for (const node of nodes ?? []) {
          const nextMatrix = node.transform ? multiplyAffine(matrix, node.transform) : matrix;
          if (node.type === "text" && node.pdfSelectable !== false && node.source) {
            const [pageX, pageY] = applyAffine(
              nextMatrix,
              (node.x ?? 0) + (node.correction ?? 0),
              node.y ?? 0
            );
            items.push({
              pageIndex,
              id: node.id,
              text: node.text,
              x: pageX,
              y: pageY,
              size: node.size ?? 20,
              scaleX: node.scaleX ?? 1,
              source: node.source
            });
          }
          if (node.children?.length) {
            visit(node.children, nextMatrix);
          }
        }
      };
      visit(page.children, [1, 0, 0, 1, 0, 0]);
    });
    return items;
  }
  function sourceParagraph(source) {
    if (source?.paragraph != null) return source.paragraph;
    if (source?.line == null) return null;
    return source.file ? `${source.file}:${source.line}` : source.line;
  }

  // engine/scene/theme.js
  var THEME_CONFIG = {
    paper: "#f5efe1",
    ink: "#1e2a36",
    frame: "#7c1823",
    guide: "rgba(30, 42, 54, 0.14)",
    guideStrong: "rgba(124, 24, 35, 0.2)",
    fullFill: "#7c1823",
    halfFill: "#c3872f",
    fullShadow: "rgba(124, 24, 35, 0.18)",
    halfShadow: "rgba(195, 135, 47, 0.22)",
    simpleBorderStroke: "rgba(124, 24, 35, 0.42)",
    plainTextFill: "#111111",
    tokenTextFill: "rgba(255, 255, 255, 0.96)",
    tokenTextShadow: "rgba(0, 0, 0, 0.28)"
  };

  // engine/scene/decorations/flower_contour.js
  var import_clipper_lib2 = __toESM(require_clipper(), 1);
  var radius = 1.4225;
  var apex = 2.442;
  var left = [];
  for (let i = 0; i <= 200; i++) {
    const angle = -Math.PI / 2 + Math.PI / 2 * i / 200;
    left.push([radius * Math.cos(angle), 1.5775 + radius * 0.8 * Math.sin(angle)]);
  }
  var controls = [[radius, 1.5775], [radius + 0.62, 1.4575], [2.82, apex - 0.4], [3, apex]];
  for (let i = 1; i <= 200; i++) {
    const t2 = i / 200, u = 1 - t2;
    left.push([0, 1].map((axis) => u ** 3 * controls[0][axis] + 3 * u * u * t2 * controls[1][axis] + 3 * u * t2 * t2 * controls[2][axis] + t2 ** 3 * controls[3][axis]));
  }
  var contour = [...left, ...left.slice(0, -1).reverse().map(([x, y]) => [6 - x, y])];
  var precision = 1e6;
  var integerPath = (points) => points.map(([x, y]) => ({ X: Math.round(x * precision), Y: Math.round(y * precision) }));
  var centerline = integerPath([[-1, contour[0][1]], ...contour, [7, contour.at(-1)[1]]]);
  var solidBody = integerPath([...contour, [6, 3], [0, 3]]);
  var bounds = integerPath([[0, 0], [6, 0], [6, 3], [0, 3]]);
  function buffer(distance) {
    const offset = new import_clipper_lib2.default.ClipperOffset(2, precision * 1e-4);
    offset.AddPath(centerline, import_clipper_lib2.default.JoinType.jtRound, import_clipper_lib2.default.EndType.etOpenButt);
    const result = [];
    offset.Execute(result, distance * precision);
    return result;
  }
  function clip(subject, clips, operation) {
    const engine = new import_clipper_lib2.default.Clipper();
    engine.AddPaths(subject, import_clipper_lib2.default.PolyType.ptSubject, true);
    engine.AddPaths(clips, import_clipper_lib2.default.PolyType.ptClip, true);
    const result = [];
    engine.Execute(operation, result, import_clipper_lib2.default.PolyFillType.pftNonZero, import_clipper_lib2.default.PolyFillType.pftNonZero);
    return result;
  }
  function path(polygons) {
    return polygons.map((points) => `M${points.map(({ X, Y }) => `${X / precision} ${Y / precision}`).join(" L")} Z`).join(" ");
  }
  var contourCache = /* @__PURE__ */ new Map();
  function createFlowerContourPath(width) {
    const cached = contourCache.get(width);
    if (cached) return cached;
    const { ctDifference, ctIntersection } = import_clipper_lib2.default.ClipType;
    const separator = buffer(width / 2);
    const body = clip(clip([solidBody], separator, ctDifference), [bounds], ctIntersection);
    const outerBand = clip(buffer(width * 1.5), [...separator, solidBody], ctDifference);
    const band = clip(outerBand, [bounds], ctIntersection);
    const result = { body: path(body), band: path(band) };
    contourCache.set(width, result);
    if (contourCache.size > 16) contourCache.delete(contourCache.keys().next().value);
    return result;
  }

  // assets/banxin/black-fishtail.svg
  var black_fishtail_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 6 4">\n  <path d="M0 0 V3 H6 V0 L3 2 Z" fill="currentColor"/>\n  <path d="M0 3.5 H6" fill="none" stroke="currentColor"/>\n</svg>\n';

  // assets/banxin/flower-fishtail.svg
  var flower_fishtail_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 6 4">\n  <!-- Default contour bands are replaced at render time to follow divider width. -->\n  <path fill="currentColor" fill-rule="evenodd" data-divider-contour="true" d="M0.000000 0.574501 L0.000000 3.000000 L6.000000 3.000000 L6.000000 0.574501 L6.000000 0.484500 L5.989111 0.484534 L5.978222 0.484637 L5.967334 0.484808 L5.956449 0.485048 L5.945567 0.485355 L5.934688 0.485732 L5.923813 0.486176 L5.912943 0.486689 L5.902078 0.487270 L5.891220 0.487919 L5.880368 0.488637 L5.869524 0.489423 L5.858689 0.490276 L5.847862 0.491198 L5.837045 0.492188 L5.826238 0.493246 L5.815443 0.494371 L5.804659 0.495564 L5.793887 0.496825 L5.783129 0.498154 L5.772384 0.499550 L5.761654 0.501013 L5.750938 0.502544 L5.740239 0.504142 L5.729556 0.505807 L5.718890 0.507540 L5.708242 0.509339 L5.697613 0.511204 L5.687002 0.513137 L5.676412 0.515136 L5.665842 0.517201 L5.655293 0.519332 L5.644766 0.521530 L5.634261 0.523793 L5.623780 0.526123 L5.613323 0.528518 L5.602890 0.530978 L5.592482 0.533504 L5.582100 0.536095 L5.571744 0.538751 L5.561416 0.541471 L5.551115 0.544256 L5.540843 0.547106 L5.530600 0.550020 L5.520387 0.552998 L5.510203 0.556040 L5.500051 0.559145 L5.489931 0.562314 L5.479843 0.565546 L5.469788 0.568841 L5.459766 0.572199 L5.449779 0.575619 L5.439826 0.579102 L5.429909 0.582647 L5.420028 0.586253 L5.410183 0.589922 L5.400376 0.593651 L5.390607 0.597442 L5.380876 0.601294 L5.371185 0.605206 L5.361533 0.609178 L5.351921 0.613211 L5.342351 0.617303 L5.332822 0.621455 L5.323335 0.625667 L5.313891 0.629937 L5.304491 0.634266 L5.295134 0.638653 L5.285822 0.643098 L5.276555 0.647601 L5.267333 0.652162 L5.258158 0.656780 L5.249029 0.661455 L5.239948 0.666186 L5.230915 0.670974 L5.221931 0.675817 L5.212995 0.680716 L5.204110 0.685671 L5.195274 0.690680 L5.186489 0.695744 L5.177755 0.700863 L5.169073 0.706035 L5.160444 0.711261 L5.151867 0.716540 L5.143344 0.721872 L5.134875 0.727257 L5.126460 0.732694 L5.118100 0.738182 L5.109796 0.743722 L5.101547 0.749313 L5.093355 0.754955 L5.085220 0.760648 L5.077143 0.766390 L5.069124 0.772181 L5.061163 0.778022 L5.053261 0.783912 L5.045418 0.789850 L5.037636 0.795837 L5.029914 0.801871 L5.022252 0.807952 L5.014652 0.814080 L5.007114 0.820254 L4.999638 0.826474 L4.992225 0.832740 L4.984875 0.839052 L4.977588 0.845408 L4.970365 0.851808 L4.963207 0.858252 L4.956114 0.864740 L4.949086 0.871271 L4.942124 0.877844 L4.935227 0.884460 L4.928398 0.891118 L4.921635 0.897817 L4.914940 0.904557 L4.908312 0.911337 L4.901752 0.918157 L4.895261 0.925017 L4.888839 0.931916 L4.882486 0.938854 L4.876203 0.945830 L4.869989 0.952844 L4.863846 0.959895 L4.857774 0.966983 L4.851773 0.974108 L4.845843 0.981269 L4.839985 0.988465 L4.834198 0.995696 L4.828485 1.002961 L4.822844 1.010261 L4.817276 1.017595 L4.811781 1.024961 L4.806360 1.032361 L4.801013 1.039792 L4.795740 1.047256 L4.790541 1.054750 L4.785418 1.062276 L4.780369 1.069832 L4.775396 1.077418 L4.770499 1.085033 L4.765678 1.092677 L4.760932 1.100350 L4.756264 1.108050 L4.751672 1.115778 L4.747156 1.123533 L4.742718 1.131315 L4.738358 1.139123 L4.734075 1.146956 L4.729870 1.154814 L4.725743 1.162697 L4.721694 1.170604 L4.717724 1.178535 L4.713833 1.186488 L4.710021 1.194465 L4.706288 1.202463 L4.702634 1.210484 L4.699059 1.218525 L4.695565 1.226587 L4.692150 1.234670 L4.688815 1.242772 L4.685561 1.250894 L4.682386 1.259034 L4.679293 1.267192 L4.676280 1.275369 L4.673348 1.283562 L4.670497 1.291773 L4.667727 1.300000 L4.665038 1.308243 L4.662431 1.316501 L4.659905 1.324774 L4.657461 1.333061 L4.655099 1.341363 L4.652819 1.349677 L4.650620 1.358005 L4.648504 1.366345 L4.646470 1.374698 L4.644518 1.383062 L4.642648 1.391436 L4.640861 1.399822 L4.639157 1.408217 L4.637535 1.416622 L4.635996 1.425036 L4.634540 1.433459 L4.633167 1.441890 L4.631876 1.450328 L4.630669 1.458774 L4.629544 1.467227 L4.628503 1.475685 L4.627545 1.484150 L4.626669 1.492619 L4.625878 1.501094 L4.625169 1.509572 L4.624544 1.518055 L4.624002 1.526541 L4.623543 1.535030 L4.623168 1.543521 L4.622876 1.552014 L4.622667 1.560509 L4.622542 1.569004 L4.622499 1.577721 L4.622265 1.582091 L4.621607 1.586418 L4.620532 1.590661 L4.619050 1.594779 L4.617175 1.598734 L4.614925 1.602488 L4.612320 1.606005 L4.609387 1.609253 L4.606151 1.612200 L4.602645 1.614820 L4.598900 1.617086 L4.594954 1.618977 L4.590842 1.620477 L4.586604 1.621570 L4.582279 1.622245 L4.577910 1.622498 L4.573537 1.622325 L4.569201 1.621728 L4.560140 1.620028 L4.551306 1.618474 L4.542446 1.617018 L4.533561 1.615659 L4.524651 1.614397 L4.515717 1.613232 L4.506760 1.612162 L4.497779 1.611188 L4.488775 1.610309 L4.479749 1.609524 L4.470701 1.608832 L4.461632 1.608234 L4.452542 1.607729 L4.443431 1.607315 L4.434300 1.606993 L4.425151 1.606763 L4.415982 1.606622 L4.406795 1.606572 L4.397590 1.606611 L4.388368 1.606739 L4.379130 1.606955 L4.369875 1.607259 L4.360605 1.607650 L4.351320 1.608128 L4.342020 1.608692 L4.332706 1.609342 L4.323379 1.610077 L4.314040 1.610896 L4.304688 1.611799 L4.295324 1.612785 L4.285950 1.613855 L4.276565 1.615006 L4.267170 1.616239 L4.257767 1.617554 L4.248354 1.618948 L4.238934 1.620423 L4.229506 1.621977 L4.220071 1.623610 L4.210630 1.625321 L4.201183 1.627110 L4.191732 1.628976 L4.182276 1.630918 L4.172816 1.632936 L4.163353 1.635029 L4.153888 1.637197 L4.144420 1.639439 L4.134951 1.641754 L4.125482 1.644142 L4.116012 1.646603 L4.106543 1.649135 L4.097075 1.651738 L4.087608 1.654412 L4.078144 1.657155 L4.068683 1.659967 L4.059226 1.662848 L4.049773 1.665797 L4.040324 1.668813 L4.030881 1.671896 L4.021444 1.675045 L4.012014 1.678259 L4.002591 1.681538 L3.993176 1.684882 L3.983770 1.688289 L3.974372 1.691758 L3.964984 1.695290 L3.955607 1.698884 L3.946241 1.702538 L3.936886 1.706253 L3.927544 1.710027 L3.918214 1.713861 L3.908898 1.717753 L3.899596 1.721703 L3.890309 1.725709 L3.881036 1.729773 L3.871780 1.733892 L3.862541 1.738066 L3.853318 1.742294 L3.844113 1.746577 L3.834927 1.750913 L3.825759 1.755301 L3.816611 1.759741 L3.807484 1.764232 L3.798377 1.768774 L3.789291 1.773366 L3.780228 1.778007 L3.771187 1.782696 L3.762169 1.787434 L3.753176 1.792218 L3.744206 1.797050 L3.735262 1.801927 L3.726344 1.806849 L3.717451 1.811816 L3.708586 1.816827 L3.699748 1.821881 L3.690938 1.826978 L3.682157 1.832116 L3.673405 1.837296 L3.664683 1.842517 L3.655992 1.847777 L3.647332 1.853076 L3.638703 1.858415 L3.630107 1.863790 L3.621543 1.869204 L3.613014 1.874653 L3.604518 1.880139 L3.596057 1.885659 L3.587631 1.891214 L3.579241 1.896803 L3.570888 1.902425 L3.562572 1.908079 L3.554294 1.913766 L3.546054 1.919483 L3.537853 1.925230 L3.529691 1.931008 L3.521570 1.936814 L3.513489 1.942649 L3.505450 1.948511 L3.497452 1.954400 L3.489497 1.960316 L3.481585 1.966257 L3.473717 1.972223 L3.465893 1.978213 L3.458114 1.984227 L3.450381 1.990264 L3.442694 1.996322 L3.435053 2.002402 L3.427460 2.008503 L3.419914 2.014624 L3.412417 2.020764 L3.404970 2.026923 L3.397572 2.033100 L3.390224 2.039294 L3.382927 2.045505 L3.375681 2.051731 L3.368488 2.057973 L3.361347 2.064229 L3.354260 2.070498 L3.347226 2.076781 L3.340247 2.083076 L3.333323 2.089383 L3.326455 2.095700 L3.319642 2.102028 L3.312887 2.108365 L3.306189 2.114711 L3.299549 2.121065 L3.292968 2.127426 L3.286446 2.133793 L3.279984 2.140167 L3.273582 2.146545 L3.267242 2.152928 L3.260963 2.159315 L3.254746 2.165704 L3.248592 2.172096 L3.242501 2.178489 L3.236474 2.184883 L3.230512 2.191277 L3.224616 2.197670 L3.218785 2.204061 L3.213020 2.210450 L3.207322 2.216836 L3.201692 2.223218 L3.196130 2.229596 L3.190637 2.235968 L3.185213 2.242334 L3.179859 2.248694 L3.174576 2.255045 L3.169364 2.261388 L3.164223 2.267722 L3.159155 2.274046 L3.154160 2.280359 L3.149238 2.286660 L3.144390 2.292949 L3.139617 2.299224 L3.134920 2.305486 L3.130298 2.311732 L3.125752 2.317963 L3.121284 2.324177 L3.116893 2.330374 L3.112580 2.336552 L3.108346 2.342711 L3.104191 2.348850 L3.100116 2.354969 L3.096122 2.361065 L3.092208 2.367139 L3.088376 2.373189 L3.084626 2.379215 L3.080959 2.385215 L3.077375 2.391189 L3.073874 2.397136 L3.070458 2.403054 L3.067126 2.408943 L3.063880 2.414802 L3.060720 2.420630 L3.057646 2.426426 L3.054658 2.432188 L3.051758 2.437916 L3.048945 2.443609 L3.046221 2.449266 L3.043585 2.454885 L3.040938 2.460684 L3.038882 2.464653 L3.036444 2.468398 L3.033645 2.471883 L3.030515 2.475073 L3.027084 2.477937 L3.023385 2.480446 L3.019456 2.482576 L3.015335 2.484306 L3.011063 2.485619 L3.006682 2.486501 L3.002235 2.486944 L2.997765 2.486944 L2.993318 2.486501 L2.988937 2.485619 L2.984665 2.484306 L2.980544 2.482576 L2.976615 2.480446 L2.972916 2.477937 L2.969485 2.475073 L2.966355 2.471883 L2.963556 2.468398 L2.961118 2.464653 L2.959062 2.460684 L2.956415 2.454885 L2.953779 2.449266 L2.951055 2.443609 L2.948242 2.437916 L2.945342 2.432188 L2.942354 2.426426 L2.939280 2.420630 L2.936120 2.414802 L2.932874 2.408943 L2.929542 2.403054 L2.926126 2.397136 L2.922625 2.391189 L2.919041 2.385215 L2.915374 2.379215 L2.911624 2.373189 L2.907792 2.367139 L2.903878 2.361065 L2.899884 2.354969 L2.895809 2.348850 L2.891654 2.342711 L2.887420 2.336552 L2.883107 2.330374 L2.878716 2.324177 L2.874248 2.317963 L2.869702 2.311732 L2.865080 2.305486 L2.860383 2.299224 L2.855610 2.292949 L2.850762 2.286660 L2.845840 2.280359 L2.840845 2.274046 L2.835777 2.267722 L2.830636 2.261388 L2.825424 2.255045 L2.820141 2.248694 L2.814787 2.242334 L2.809363 2.235968 L2.803870 2.229596 L2.798308 2.223218 L2.792678 2.216836 L2.786980 2.210450 L2.781215 2.204061 L2.775384 2.197670 L2.769488 2.191277 L2.763526 2.184883 L2.757499 2.178489 L2.751408 2.172096 L2.745254 2.165704 L2.739037 2.159315 L2.732758 2.152928 L2.726418 2.146545 L2.720016 2.140167 L2.713554 2.133793 L2.707032 2.127426 L2.700451 2.121065 L2.693811 2.114711 L2.687113 2.108365 L2.680358 2.102028 L2.673545 2.095700 L2.666677 2.089383 L2.659753 2.083076 L2.652774 2.076781 L2.645740 2.070498 L2.638653 2.064229 L2.631512 2.057973 L2.624319 2.051731 L2.617073 2.045505 L2.609776 2.039294 L2.602428 2.033100 L2.595030 2.026923 L2.587583 2.020764 L2.580086 2.014624 L2.572540 2.008503 L2.564947 2.002402 L2.557306 1.996322 L2.549619 1.990264 L2.541886 1.984227 L2.534107 1.978213 L2.526283 1.972223 L2.518415 1.966257 L2.510503 1.960316 L2.502548 1.954400 L2.494550 1.948511 L2.486511 1.942649 L2.478430 1.936814 L2.470309 1.931008 L2.462147 1.925230 L2.453946 1.919483 L2.445706 1.913766 L2.437428 1.908079 L2.429112 1.902425 L2.420759 1.896803 L2.412369 1.891214 L2.403943 1.885659 L2.395482 1.880139 L2.386986 1.874653 L2.378457 1.869204 L2.369893 1.863790 L2.361297 1.858415 L2.352668 1.853076 L2.344008 1.847777 L2.335317 1.842517 L2.326595 1.837296 L2.317843 1.832116 L2.309062 1.826978 L2.300252 1.821881 L2.291414 1.816827 L2.282549 1.811816 L2.273656 1.806849 L2.264738 1.801927 L2.255794 1.797050 L2.246824 1.792218 L2.237831 1.787434 L2.228813 1.782696 L2.219772 1.778007 L2.210709 1.773366 L2.201623 1.768774 L2.192516 1.764232 L2.183389 1.759741 L2.174241 1.755301 L2.165073 1.750913 L2.155887 1.746577 L2.146682 1.742294 L2.137459 1.738066 L2.128220 1.733892 L2.118964 1.729773 L2.109691 1.725709 L2.100404 1.721703 L2.091102 1.717753 L2.081786 1.713861 L2.072456 1.710027 L2.063114 1.706253 L2.053759 1.702538 L2.044393 1.698884 L2.035016 1.695290 L2.025628 1.691758 L2.016230 1.688289 L2.006824 1.684882 L1.997409 1.681538 L1.987986 1.678259 L1.978556 1.675045 L1.969119 1.671896 L1.959676 1.668813 L1.950227 1.665797 L1.940774 1.662848 L1.931317 1.659967 L1.921856 1.657155 L1.912392 1.654412 L1.902925 1.651738 L1.893457 1.649135 L1.883988 1.646603 L1.874518 1.644142 L1.865049 1.641754 L1.855580 1.639439 L1.846112 1.637197 L1.836647 1.635029 L1.827184 1.632936 L1.817724 1.630918 L1.808268 1.628976 L1.798817 1.627110 L1.789370 1.625321 L1.779929 1.623610 L1.770494 1.621977 L1.761066 1.620423 L1.751646 1.618948 L1.742233 1.617554 L1.732830 1.616239 L1.723435 1.615006 L1.714050 1.613855 L1.704676 1.612785 L1.695312 1.611799 L1.685960 1.610896 L1.676621 1.610077 L1.667294 1.609342 L1.657980 1.608692 L1.648680 1.608128 L1.639395 1.607650 L1.630125 1.607259 L1.620870 1.606955 L1.611632 1.606739 L1.602410 1.606611 L1.593205 1.606572 L1.584018 1.606622 L1.574849 1.606763 L1.565700 1.606993 L1.556569 1.607315 L1.547458 1.607729 L1.538368 1.608234 L1.529299 1.608832 L1.520251 1.609524 L1.511225 1.610309 L1.502221 1.611188 L1.493240 1.612162 L1.484283 1.613232 L1.475349 1.614397 L1.466439 1.615659 L1.457554 1.617018 L1.448694 1.618474 L1.439860 1.620028 L1.430799 1.621728 L1.426463 1.622325 L1.422090 1.622498 L1.417721 1.622245 L1.413396 1.621570 L1.409158 1.620477 L1.405046 1.618977 L1.401100 1.617086 L1.397355 1.614820 L1.393849 1.612200 L1.390613 1.609253 L1.387680 1.606005 L1.385075 1.602488 L1.382825 1.598734 L1.380950 1.594779 L1.379468 1.590661 L1.378393 1.586418 L1.377735 1.582091 L1.377501 1.577721 L1.377458 1.569004 L1.377333 1.560509 L1.377124 1.552014 L1.376832 1.543521 L1.376457 1.535030 L1.375998 1.526541 L1.375456 1.518055 L1.374831 1.509572 L1.374122 1.501094 L1.373331 1.492619 L1.372455 1.484150 L1.371497 1.475685 L1.370456 1.467227 L1.369331 1.458774 L1.368124 1.450328 L1.366833 1.441890 L1.365460 1.433459 L1.364004 1.425036 L1.362465 1.416622 L1.360843 1.408217 L1.359139 1.399822 L1.357352 1.391436 L1.355482 1.383062 L1.353530 1.374698 L1.351496 1.366345 L1.349380 1.358005 L1.347181 1.349677 L1.344901 1.341363 L1.342539 1.333061 L1.340095 1.324774 L1.337569 1.316501 L1.334962 1.308243 L1.332273 1.300000 L1.329503 1.291773 L1.326652 1.283562 L1.323720 1.275369 L1.320707 1.267192 L1.317614 1.259034 L1.314439 1.250894 L1.311185 1.242772 L1.307850 1.234670 L1.304435 1.226587 L1.300941 1.218525 L1.297366 1.210484 L1.293712 1.202463 L1.289979 1.194465 L1.286167 1.186488 L1.282276 1.178535 L1.278306 1.170604 L1.274257 1.162697 L1.270130 1.154814 L1.265925 1.146956 L1.261642 1.139123 L1.257282 1.131315 L1.252844 1.123533 L1.248328 1.115778 L1.243736 1.108050 L1.239068 1.100350 L1.234322 1.092677 L1.229501 1.085033 L1.224604 1.077418 L1.219631 1.069832 L1.214582 1.062276 L1.209459 1.054750 L1.204260 1.047256 L1.198987 1.039792 L1.193640 1.032361 L1.188219 1.024961 L1.182724 1.017595 L1.177156 1.010261 L1.171515 1.002961 L1.165802 0.995696 L1.160015 0.988465 L1.154157 0.981269 L1.148227 0.974108 L1.142226 0.966983 L1.136154 0.959895 L1.130011 0.952844 L1.123797 0.945830 L1.117514 0.938854 L1.111161 0.931916 L1.104739 0.925017 L1.098248 0.918157 L1.091688 0.911337 L1.085060 0.904557 L1.078365 0.897817 L1.071602 0.891118 L1.064773 0.884460 L1.057876 0.877844 L1.050914 0.871271 L1.043886 0.864740 L1.036793 0.858252 L1.029635 0.851808 L1.022412 0.845408 L1.015125 0.839052 L1.007775 0.832740 L1.000362 0.826474 L0.992886 0.820254 L0.985348 0.814080 L0.977748 0.807952 L0.970086 0.801871 L0.962364 0.795837 L0.954582 0.789850 L0.946739 0.783912 L0.938837 0.778022 L0.930876 0.772181 L0.922857 0.766390 L0.914780 0.760648 L0.906645 0.754955 L0.898453 0.749313 L0.890204 0.743722 L0.881900 0.738182 L0.873540 0.732694 L0.865125 0.727257 L0.856656 0.721872 L0.848133 0.716540 L0.839556 0.711261 L0.830927 0.706035 L0.822245 0.700863 L0.813511 0.695744 L0.804726 0.690680 L0.795890 0.685671 L0.787005 0.680716 L0.778069 0.675817 L0.769085 0.670974 L0.760052 0.666186 L0.750971 0.661455 L0.741842 0.656780 L0.732667 0.652162 L0.723445 0.647601 L0.714178 0.643098 L0.704866 0.638653 L0.695509 0.634266 L0.686109 0.629937 L0.676665 0.625667 L0.667178 0.621455 L0.657649 0.617303 L0.648079 0.613211 L0.638467 0.609178 L0.628815 0.605206 L0.619124 0.601294 L0.609393 0.597442 L0.599624 0.593651 L0.589817 0.589922 L0.579972 0.586253 L0.570091 0.582647 L0.560174 0.579102 L0.550221 0.575619 L0.540234 0.572199 L0.530212 0.568841 L0.520157 0.565546 L0.510069 0.562314 L0.499949 0.559145 L0.489797 0.556040 L0.479613 0.552998 L0.469400 0.550020 L0.459157 0.547106 L0.448885 0.544256 L0.438584 0.541471 L0.428256 0.538751 L0.417900 0.536095 L0.407518 0.533504 L0.397110 0.530978 L0.386677 0.528518 L0.376220 0.526123 L0.365739 0.523793 L0.355234 0.521530 L0.344707 0.519332 L0.334158 0.517201 L0.323588 0.515136 L0.312998 0.513137 L0.302387 0.511204 L0.291758 0.509339 L0.281110 0.507540 L0.270444 0.505807 L0.259761 0.504142 L0.249062 0.502544 L0.238346 0.501013 L0.227616 0.499550 L0.216871 0.498154 L0.206113 0.496825 L0.195341 0.495564 L0.184557 0.494371 L0.173762 0.493246 L0.162955 0.492188 L0.152138 0.491198 L0.141311 0.490276 L0.130476 0.489423 L0.119632 0.488637 L0.108780 0.487919 L0.097922 0.487270 L0.087057 0.486689 L0.076187 0.486176 L0.065312 0.485732 L0.054433 0.485355 L0.043551 0.485048 L0.032666 0.484808 L0.021778 0.484637 L0.010889 0.484534 L0.000000 0.484500 L0.000000 0.574501 L0.000000 0.574501 Z  M5.988404 0.304536 L5.987555 0.304541 L5.976384 0.304646 L5.975536 0.304657 L5.964366 0.304833 L5.963517 0.304849 L5.952349 0.305094 L5.951501 0.305116 L5.940336 0.305431 L5.939488 0.305458 L5.928326 0.305844 L5.927477 0.305876 L5.916320 0.306332 L5.915471 0.306369 L5.904318 0.306896 L5.903470 0.306938 L5.892323 0.307535 L5.891474 0.307583 L5.880333 0.308249 L5.879485 0.308302 L5.868350 0.309038 L5.867502 0.309097 L5.856375 0.309903 L5.855527 0.309968 L5.844408 0.310844 L5.843560 0.310913 L5.832450 0.311859 L5.831602 0.311934 L5.820502 0.312950 L5.819653 0.313030 L5.808563 0.314115 L5.807715 0.314201 L5.796636 0.315356 L5.795787 0.315447 L5.784720 0.316672 L5.783872 0.316769 L5.772817 0.318063 L5.771968 0.318165 L5.760927 0.319528 L5.760078 0.319636 L5.749050 0.321069 L5.748201 0.321182 L5.737187 0.322684 L5.736338 0.322802 L5.725340 0.324374 L5.724491 0.324498 L5.713508 0.326138 L5.712659 0.326268 L5.701693 0.327977 L5.700844 0.328112 L5.689895 0.329890 L5.689045 0.330031 L5.678114 0.331878 L5.677265 0.332024 L5.666352 0.333939 L5.665503 0.334091 L5.654609 0.336075 L5.653759 0.336233 L5.642886 0.338285 L5.642036 0.338448 L5.631183 0.340569 L5.630333 0.340738 L5.619501 0.342927 L5.618651 0.343101 L5.607841 0.345358 L5.606991 0.345538 L5.596203 0.347863 L5.595353 0.348049 L5.584589 0.350441 L5.583739 0.350633 L5.572998 0.353093 L5.572148 0.353290 L5.561432 0.355818 L5.560581 0.356021 L5.549890 0.358615 L5.549040 0.358825 L5.538375 0.361486 L5.537525 0.361701 L5.526886 0.364430 L5.526036 0.364651 L5.515424 0.367446 L5.514574 0.367673 L5.503989 0.370535 L5.503139 0.370768 L5.492584 0.373696 L5.491733 0.373935 L5.481207 0.376929 L5.480357 0.377174 L5.469860 0.380235 L5.469010 0.380486 L5.458543 0.383612 L5.457693 0.383869 L5.447258 0.387061 L5.446407 0.387325 L5.436004 0.390582 L5.435154 0.390851 L5.424782 0.394174 L5.423932 0.394450 L5.413593 0.397838 L5.412743 0.398119 L5.402439 0.401572 L5.401589 0.401860 L5.391318 0.405377 L5.390468 0.405671 L5.380232 0.409253 L5.379382 0.409554 L5.369182 0.413200 L5.368333 0.413507 L5.358168 0.417217 L5.357319 0.417530 L5.347191 0.421304 L5.346342 0.421623 L5.336252 0.425461 L5.335403 0.425787 L5.325350 0.429687 L5.324502 0.430020 L5.314488 0.433984 L5.313639 0.434323 L5.303665 0.438349 L5.302816 0.438695 L5.292882 0.442784 L5.292034 0.443137 L5.282140 0.447288 L5.281292 0.447647 L5.271439 0.451860 L5.270591 0.452226 L5.260780 0.456501 L5.259932 0.456874 L5.250163 0.461210 L5.249316 0.461590 L5.239590 0.465987 L5.238744 0.466374 L5.229061 0.470832 L5.228215 0.471226 L5.218576 0.475745 L5.217731 0.476145 L5.208137 0.480725 L5.207291 0.481132 L5.197743 0.485772 L5.196898 0.486186 L5.187395 0.490886 L5.186551 0.491307 L5.177094 0.496067 L5.176251 0.496495 L5.166841 0.501314 L5.165999 0.501749 L5.156637 0.506627 L5.155794 0.507069 L5.146481 0.512006 L5.145639 0.512456 L5.136374 0.517450 L5.135533 0.517908 L5.126318 0.522960 L5.125478 0.523425 L5.116312 0.528535 L5.115473 0.529007 L5.106357 0.534175 L5.105519 0.534654 L5.096455 0.539880 L5.095617 0.540366 L5.086604 0.545648 L5.085768 0.546143 L5.076807 0.551481 L5.075972 0.551983 L5.067064 0.557377 L5.066229 0.557887 L5.057375 0.563337 L5.056541 0.563854 L5.047740 0.569360 L5.046908 0.569885 L5.038162 0.575446 L5.037330 0.575978 L5.028639 0.581594 L5.027809 0.582135 L5.019173 0.587805 L5.018344 0.588353 L5.009764 0.594077 L5.008937 0.594633 L5.000413 0.600411 L4.999587 0.600976 L4.991120 0.606807 L4.990296 0.607379 L4.981886 0.613263 L4.981064 0.613844 L4.972712 0.619781 L4.971891 0.620369 L4.963599 0.626358 L4.962779 0.626955 L4.954545 0.632996 L4.953728 0.633600 L4.945554 0.639693 L4.944738 0.640306 L4.936624 0.646450 L4.935810 0.647071 L4.927756 0.653266 L4.926944 0.653895 L4.918952 0.660140 L4.918142 0.660778 L4.910211 0.667073 L4.909403 0.667719 L4.901534 0.674064 L4.900729 0.674719 L4.892922 0.681113 L4.892119 0.681776 L4.884376 0.688219 L4.883575 0.688890 L4.875895 0.695382 L4.875097 0.696062 L4.867481 0.702601 L4.866685 0.703290 L4.859133 0.709877 L4.858340 0.710574 L4.850854 0.717209 L4.850063 0.717915 L4.842642 0.724596 L4.841854 0.725311 L4.834499 0.732038 L4.833714 0.732762 L4.826425 0.739535 L4.825643 0.740268 L4.818421 0.747087 L4.817642 0.747828 L4.810487 0.754692 L4.809711 0.755442 L4.802624 0.762351 L4.801851 0.763110 L4.794832 0.770063 L4.794063 0.770831 L4.787112 0.777828 L4.786347 0.778605 L4.779464 0.785645 L4.778703 0.786431 L4.771890 0.793515 L4.771132 0.794309 L4.764389 0.801435 L4.763635 0.802239 L4.756962 0.809407 L4.756212 0.810220 L4.749610 0.817430 L4.748864 0.818251 L4.742332 0.825503 L4.741590 0.826333 L4.735130 0.833626 L4.734393 0.834465 L4.728005 0.841798 L4.727271 0.842646 L4.720956 0.850019 L4.720227 0.850876 L4.713984 0.858288 L4.713260 0.859155 L4.707089 0.866606 L4.706370 0.867482 L4.700273 0.874971 L4.699559 0.875856 L4.693535 0.883384 L4.692826 0.884278 L4.686877 0.891843 L4.686173 0.892746 L4.680298 0.900348 L4.679599 0.901260 L4.673799 0.908900 L4.673106 0.909821 L4.667381 0.917496 L4.666694 0.918426 L4.661044 0.926137 L4.660362 0.927076 L4.654789 0.934822 L4.654113 0.935771 L4.648616 0.943552 L4.647946 0.944509 L4.642525 0.952324 L4.641861 0.953290 L4.636517 0.961139 L4.635860 0.962115 L4.630593 0.969997 L4.629942 0.970981 L4.624753 0.978896 L4.624108 0.979889 L4.618997 0.987837 L4.618359 0.988839 L4.613326 0.996818 L4.612695 0.997829 L4.607740 1.005840 L4.607116 1.006859 L4.602240 1.014901 L4.601623 1.015929 L4.596827 1.024001 L4.596217 1.025037 L4.591500 1.033140 L4.590897 1.034185 L4.586260 1.042316 L4.585665 1.043370 L4.581108 1.051530 L4.580521 1.052593 L4.576043 1.060781 L4.575464 1.061852 L4.571067 1.070069 L4.570496 1.071148 L4.566180 1.079392 L4.565617 1.080479 L4.561382 1.088750 L4.560828 1.089846 L4.556674 1.098143 L4.556128 1.099246 L4.552056 1.107569 L4.551518 1.108681 L4.547528 1.117030 L4.546999 1.118149 L4.543091 1.126522 L4.542571 1.127650 L4.538746 1.136047 L4.538235 1.137183 L4.534491 1.145604 L4.533990 1.146747 L4.530329 1.155192 L4.529837 1.156342 L4.526260 1.164809 L4.525777 1.165967 L4.522283 1.174457 L4.521809 1.175622 L4.518399 1.184133 L4.517935 1.185306 L4.514608 1.193838 L4.514154 1.195018 L4.510911 1.203571 L4.510468 1.204757 L4.507309 1.213330 L4.506875 1.214524 L4.503800 1.223117 L4.503377 1.224317 L4.500387 1.232929 L4.499974 1.234135 L4.497069 1.242766 L4.496666 1.243979 L4.493846 1.252627 L4.493454 1.253846 L4.490718 1.262512 L4.490338 1.263738 L4.487687 1.272420 L4.487317 1.273652 L4.484752 1.282351 L4.484393 1.283589 L4.481913 1.292303 L4.481566 1.293547 L4.479172 1.302277 L4.478836 1.303525 L4.476527 1.312270 L4.476203 1.313524 L4.473980 1.322284 L4.473667 1.323543 L4.471530 1.332316 L4.471229 1.333580 L4.469178 1.342366 L4.468889 1.343635 L4.466925 1.352434 L4.466647 1.353707 L4.464769 1.362518 L4.464503 1.363796 L4.462712 1.372618 L4.462458 1.373901 L4.460754 1.382734 L4.460512 1.384021 L4.458895 1.392864 L4.458665 1.394155 L4.457134 1.403008 L4.456917 1.404302 L4.455473 1.413165 L4.455268 1.414463 L4.453912 1.423335 L4.453719 1.424636 L4.453298 1.427578 L4.451364 1.427490 L4.450000 1.427435 L4.440417 1.427097 L4.439066 1.427056 L4.429467 1.426814 L4.428129 1.426787 L4.418516 1.426640 L4.417190 1.426626 L4.407564 1.426573 L4.406251 1.426572 L4.396611 1.426613 L4.395311 1.426625 L4.385658 1.426759 L4.384371 1.426783 L4.374706 1.427009 L4.373432 1.427045 L4.363755 1.427363 L4.362495 1.427410 L4.352807 1.427819 L4.351560 1.427877 L4.341861 1.428377 L4.340627 1.428446 L4.330918 1.429035 L4.329698 1.429114 L4.319979 1.429792 L4.318772 1.429882 L4.309045 1.430648 L4.307851 1.430748 L4.298115 1.431602 L4.296934 1.431710 L4.287191 1.432651 L4.286023 1.432769 L4.276272 1.433796 L4.275117 1.433923 L4.265360 1.435036 L4.264219 1.435171 L4.254455 1.436369 L4.253327 1.436512 L4.243558 1.437795 L4.242442 1.437946 L4.232668 1.439312 L4.231565 1.439471 L4.221787 1.440920 L4.220697 1.441086 L4.210915 1.442617 L4.209837 1.442790 L4.200052 1.444403 L4.198987 1.444583 L4.189199 1.446277 L4.188146 1.446464 L4.178356 1.448238 L4.177316 1.448431 L4.167524 1.450285 L4.166496 1.450484 L4.156703 1.452417 L4.155687 1.452621 L4.145894 1.454633 L4.144890 1.454843 L4.135097 1.456932 L4.134105 1.457148 L4.124313 1.459314 L4.123332 1.459535 L4.113541 1.461777 L4.112571 1.462003 L4.102783 1.464321 L4.101825 1.464551 L4.092038 1.466944 L4.091091 1.467179 L4.081308 1.469647 L4.080372 1.469886 L4.070592 1.472427 L4.069667 1.472671 L4.059892 1.475285 L4.058978 1.475533 L4.049207 1.478220 L4.048303 1.478471 L4.038537 1.481229 L4.037644 1.481485 L4.027884 1.484314 L4.027002 1.484573 L4.017248 1.487472 L4.016376 1.487735 L4.006629 1.490704 L4.005767 1.490970 L3.996028 1.494008 L3.995175 1.494277 L3.985444 1.497383 L3.984601 1.497655 L3.974879 1.500830 L3.974046 1.501105 L3.964333 1.504346 L3.963509 1.504624 L3.953806 1.507931 L3.952991 1.508211 L3.943298 1.511585 L3.942492 1.511868 L3.932810 1.515306 L3.932014 1.515591 L3.922343 1.519094 L3.921556 1.519382 L3.911897 1.522948 L3.911118 1.523238 L3.901472 1.526867 L3.900701 1.527160 L3.891069 1.530852 L3.890306 1.531146 L3.880687 1.534899 L3.879933 1.535196 L3.870329 1.539010 L3.869583 1.539309 L3.859993 1.543184 L3.859255 1.543484 L3.849680 1.547418 L3.848950 1.547721 L3.839392 1.551714 L3.838669 1.552018 L3.829127 1.556070 L3.828412 1.556376 L3.818887 1.560485 L3.818179 1.560793 L3.808673 1.564959 L3.807972 1.565269 L3.798483 1.569491 L3.797789 1.569802 L3.788320 1.574080 L3.787633 1.574393 L3.778182 1.578726 L3.777502 1.579040 L3.768072 1.583427 L3.767398 1.583743 L3.757989 1.588184 L3.757322 1.588501 L3.747933 1.592995 L3.747272 1.593314 L3.737905 1.597860 L3.737251 1.598180 L3.727906 1.602778 L3.727258 1.603099 L3.717935 1.607748 L3.717293 1.608071 L3.707994 1.612770 L3.707358 1.613094 L3.698083 1.617843 L3.697452 1.618169 L3.688202 1.622967 L3.687577 1.623293 L3.678352 1.628140 L3.677732 1.628467 L3.668532 1.633361 L3.667918 1.633690 L3.658744 1.638632 L3.658135 1.638962 L3.648988 1.643949 L3.648384 1.644281 L3.639265 1.649314 L3.638666 1.649647 L3.629574 1.654725 L3.628980 1.655059 L3.619917 1.660181 L3.619327 1.660517 L3.610293 1.665683 L3.609708 1.666020 L3.600704 1.671229 L3.600123 1.671567 L3.591149 1.676818 L3.590573 1.677157 L3.581630 1.682450 L3.581057 1.682791 L3.572145 1.688125 L3.571577 1.688467 L3.562697 1.693842 L3.562133 1.694185 L3.553286 1.699599 L3.552726 1.699944 L3.543911 1.705397 L3.543355 1.705743 L3.534574 1.711234 L3.534021 1.711582 L3.525274 1.717111 L3.524725 1.717460 L3.516013 1.723026 L3.515467 1.723376 L3.506790 1.728979 L3.506248 1.729330 L3.497607 1.734969 L3.497068 1.735322 L3.488463 1.740995 L3.487928 1.741350 L3.479360 1.747058 L3.478827 1.747414 L3.470297 1.753156 L3.469767 1.753514 L3.461275 1.759288 L3.460748 1.759648 L3.452295 1.765454 L3.451770 1.765816 L3.443356 1.771654 L3.442835 1.772018 L3.434460 1.777887 L3.433941 1.778253 L3.425607 1.784152 L3.425091 1.784519 L3.416798 1.790449 L3.416284 1.790818 L3.408032 1.796776 L3.407520 1.797147 L3.399310 1.803134 L3.398801 1.803507 L3.390634 1.809522 L3.390126 1.809897 L3.382002 1.815938 L3.381497 1.816316 L3.373417 1.822384 L3.372913 1.822764 L3.364877 1.828857 L3.364375 1.829239 L3.356384 1.835357 L3.355884 1.835742 L3.347939 1.841885 L3.347440 1.842272 L3.339541 1.848438 L3.339044 1.848828 L3.331191 1.855017 L3.330695 1.855410 L3.322889 1.861621 L3.322395 1.862017 L3.314637 1.868250 L3.314144 1.868648 L3.306434 1.874902 L3.305942 1.875303 L3.298281 1.881578 L3.297790 1.881982 L3.290179 1.888276 L3.289689 1.888683 L3.282128 1.894996 L3.281638 1.895407 L3.274127 1.901738 L3.273639 1.902152 L3.266179 1.908501 L3.265691 1.908918 L3.258283 1.915284 L3.257796 1.915705 L3.250440 1.922087 L3.249954 1.922512 L3.242651 1.928910 L3.242164 1.929338 L3.234915 1.935751 L3.234429 1.936183 L3.227233 1.942611 L3.226747 1.943047 L3.219606 1.949488 L3.219121 1.949928 L3.212035 1.956382 L3.211549 1.956827 L3.204519 1.963293 L3.204033 1.963742 L3.197059 1.970220 L3.196573 1.970674 L3.189655 1.977163 L3.189169 1.977621 L3.182309 1.984121 L3.181823 1.984584 L3.175021 1.991093 L3.174534 1.991561 L3.167790 1.998079 L3.167303 1.998553 L3.160618 2.005079 L3.160130 2.005558 L3.153505 2.012092 L3.153017 2.012577 L3.146452 2.019118 L3.145962 2.019608 L3.139458 2.026155 L3.138968 2.026651 L3.132525 2.033204 L3.132034 2.033707 L3.125653 2.040265 L3.125161 2.040774 L3.118842 2.047336 L3.118349 2.047851 L3.112093 2.054417 L3.111599 2.054939 L3.105407 2.061508 L3.104911 2.062038 L3.098783 2.068609 L3.098286 2.069145 L3.092223 2.075718 L3.091724 2.076262 L3.085726 2.082836 L3.085226 2.083388 L3.079294 2.089962 L3.078792 2.090522 L3.072926 2.097096 L3.072422 2.097664 L3.066624 2.104237 L3.066118 2.104814 L3.060387 2.111385 L3.059879 2.111971 L3.054217 2.118540 L3.053707 2.119134 L3.048113 2.125700 L3.047601 2.126305 L3.042076 2.132867 L3.041562 2.133481 L3.036107 2.140039 L3.035591 2.140664 L3.030206 2.147217 L3.029687 2.147852 L3.024374 2.154399 L3.023853 2.155045 L3.018611 2.161586 L3.018087 2.162243 L3.012917 2.168777 L3.012391 2.169446 L3.007293 2.175972 L3.006765 2.176653 L3.001741 2.183171 L3.001209 2.183865 L3.000000 2.185455 L2.998791 2.183865 L2.998259 2.183171 L2.993235 2.176653 L2.992707 2.175972 L2.987609 2.169446 L2.987083 2.168777 L2.981913 2.162243 L2.981389 2.161586 L2.976147 2.155045 L2.975626 2.154399 L2.970313 2.147852 L2.969794 2.147217 L2.964409 2.140664 L2.963893 2.140039 L2.958438 2.133481 L2.957924 2.132867 L2.952399 2.126305 L2.951887 2.125700 L2.946293 2.119134 L2.945783 2.118540 L2.940121 2.111971 L2.939613 2.111385 L2.933882 2.104814 L2.933376 2.104237 L2.927578 2.097664 L2.927074 2.097096 L2.921208 2.090522 L2.920706 2.089962 L2.914774 2.083388 L2.914274 2.082836 L2.908276 2.076262 L2.907777 2.075718 L2.901714 2.069145 L2.901217 2.068609 L2.895089 2.062038 L2.894593 2.061508 L2.888401 2.054939 L2.887907 2.054417 L2.881651 2.047851 L2.881158 2.047336 L2.874839 2.040774 L2.874347 2.040265 L2.867966 2.033707 L2.867475 2.033204 L2.861032 2.026651 L2.860542 2.026155 L2.854038 2.019608 L2.853548 2.019118 L2.846983 2.012577 L2.846495 2.012092 L2.839870 2.005558 L2.839382 2.005079 L2.832697 1.998553 L2.832210 1.998079 L2.825466 1.991561 L2.824979 1.991093 L2.818177 1.984584 L2.817691 1.984121 L2.810831 1.977621 L2.810345 1.977163 L2.803427 1.970674 L2.802941 1.970220 L2.795967 1.963742 L2.795481 1.963293 L2.788451 1.956827 L2.787965 1.956382 L2.780879 1.949928 L2.780394 1.949488 L2.773253 1.943047 L2.772767 1.942611 L2.765571 1.936183 L2.765085 1.935751 L2.757836 1.929338 L2.757349 1.928910 L2.750046 1.922512 L2.749560 1.922087 L2.742204 1.915705 L2.741717 1.915284 L2.734309 1.908918 L2.733821 1.908501 L2.726361 1.902152 L2.725873 1.901738 L2.718362 1.895407 L2.717872 1.894996 L2.710311 1.888683 L2.709821 1.888276 L2.702210 1.881982 L2.701719 1.881578 L2.694058 1.875303 L2.693566 1.874902 L2.685856 1.868648 L2.685363 1.868250 L2.677605 1.862017 L2.677111 1.861621 L2.669305 1.855410 L2.668809 1.855017 L2.660956 1.848828 L2.660459 1.848438 L2.652560 1.842272 L2.652061 1.841885 L2.644116 1.835742 L2.643616 1.835357 L2.635625 1.829239 L2.635123 1.828857 L2.627087 1.822764 L2.626583 1.822384 L2.618503 1.816316 L2.617998 1.815938 L2.609874 1.809897 L2.609366 1.809522 L2.601199 1.803507 L2.600690 1.803134 L2.592480 1.797147 L2.591968 1.796776 L2.583716 1.790818 L2.583202 1.790449 L2.574909 1.784519 L2.574393 1.784152 L2.566059 1.778253 L2.565540 1.777887 L2.557165 1.772018 L2.556644 1.771654 L2.548230 1.765816 L2.547705 1.765454 L2.539252 1.759648 L2.538725 1.759288 L2.530233 1.753514 L2.529703 1.753156 L2.521173 1.747414 L2.520640 1.747058 L2.512072 1.741350 L2.511537 1.740995 L2.502932 1.735322 L2.502393 1.734969 L2.493752 1.729330 L2.493210 1.728979 L2.484533 1.723376 L2.483987 1.723026 L2.475275 1.717460 L2.474726 1.717111 L2.465979 1.711582 L2.465426 1.711234 L2.456645 1.705743 L2.456089 1.705397 L2.447274 1.699944 L2.446714 1.699599 L2.437867 1.694185 L2.437303 1.693842 L2.428423 1.688467 L2.427855 1.688125 L2.418943 1.682791 L2.418370 1.682450 L2.409427 1.677157 L2.408851 1.676818 L2.399877 1.671567 L2.399296 1.671229 L2.390292 1.666020 L2.389707 1.665683 L2.380673 1.660517 L2.380083 1.660181 L2.371020 1.655059 L2.370426 1.654725 L2.361334 1.649647 L2.360735 1.649314 L2.351616 1.644281 L2.351012 1.643949 L2.341865 1.638962 L2.341256 1.638632 L2.332082 1.633690 L2.331468 1.633361 L2.322268 1.628467 L2.321648 1.628140 L2.312423 1.623293 L2.311798 1.622967 L2.302548 1.618169 L2.301917 1.617843 L2.292642 1.613094 L2.292006 1.612770 L2.282707 1.608071 L2.282065 1.607748 L2.272742 1.603099 L2.272094 1.602778 L2.262749 1.598180 L2.262095 1.597860 L2.252728 1.593314 L2.252067 1.592995 L2.242678 1.588501 L2.242011 1.588184 L2.232602 1.583743 L2.231928 1.583427 L2.222498 1.579040 L2.221818 1.578726 L2.212367 1.574393 L2.211680 1.574080 L2.202211 1.569802 L2.201517 1.569491 L2.192028 1.565269 L2.191327 1.564959 L2.181821 1.560793 L2.181113 1.560485 L2.171588 1.556376 L2.170873 1.556070 L2.161331 1.552018 L2.160608 1.551714 L2.151050 1.547721 L2.150320 1.547418 L2.140745 1.543484 L2.140007 1.543184 L2.130417 1.539309 L2.129671 1.539010 L2.120067 1.535196 L2.119313 1.534899 L2.109694 1.531146 L2.108931 1.530852 L2.099299 1.527160 L2.098528 1.526867 L2.088882 1.523238 L2.088103 1.522948 L2.078444 1.519382 L2.077657 1.519094 L2.067986 1.515591 L2.067190 1.515306 L2.057508 1.511868 L2.056702 1.511585 L2.047009 1.508211 L2.046194 1.507931 L2.036491 1.504624 L2.035667 1.504346 L2.025954 1.501105 L2.025121 1.500830 L2.015399 1.497655 L2.014556 1.497383 L2.004825 1.494277 L2.003972 1.494008 L1.994233 1.490970 L1.993371 1.490704 L1.983624 1.487735 L1.982752 1.487472 L1.972998 1.484573 L1.972116 1.484314 L1.962356 1.481485 L1.961463 1.481229 L1.951697 1.478471 L1.950793 1.478220 L1.941022 1.475533 L1.940108 1.475285 L1.930333 1.472671 L1.929408 1.472427 L1.919628 1.469886 L1.918692 1.469647 L1.908909 1.467179 L1.907962 1.466944 L1.898175 1.464551 L1.897217 1.464321 L1.887429 1.462003 L1.886459 1.461777 L1.876668 1.459535 L1.875687 1.459314 L1.865895 1.457148 L1.864903 1.456932 L1.855110 1.454843 L1.854106 1.454633 L1.844313 1.452621 L1.843297 1.452417 L1.833504 1.450484 L1.832476 1.450285 L1.822684 1.448431 L1.821644 1.448238 L1.811854 1.446464 L1.810801 1.446277 L1.801013 1.444583 L1.799948 1.444403 L1.790163 1.442790 L1.789085 1.442617 L1.779303 1.441086 L1.778213 1.440920 L1.768435 1.439471 L1.767332 1.439312 L1.757558 1.437946 L1.756442 1.437795 L1.746673 1.436512 L1.745545 1.436369 L1.735781 1.435171 L1.734640 1.435036 L1.724883 1.433923 L1.723728 1.433796 L1.713977 1.432769 L1.712809 1.432651 L1.703066 1.431710 L1.701885 1.431602 L1.692149 1.430748 L1.690955 1.430648 L1.681228 1.429882 L1.680021 1.429792 L1.670302 1.429114 L1.669082 1.429035 L1.659373 1.428446 L1.658139 1.428377 L1.648440 1.427877 L1.647193 1.427819 L1.637505 1.427410 L1.636245 1.427363 L1.626568 1.427045 L1.625294 1.427009 L1.615629 1.426783 L1.614342 1.426759 L1.604689 1.426625 L1.603389 1.426613 L1.593749 1.426572 L1.592436 1.426573 L1.582810 1.426626 L1.581484 1.426640 L1.571871 1.426787 L1.570533 1.426814 L1.560934 1.427056 L1.559583 1.427097 L1.550000 1.427435 L1.548636 1.427490 L1.546702 1.427578 L1.546281 1.424636 L1.546088 1.423335 L1.544732 1.414463 L1.544527 1.413165 L1.543083 1.404302 L1.542866 1.403008 L1.541335 1.394155 L1.541105 1.392864 L1.539488 1.384021 L1.539246 1.382734 L1.537542 1.373901 L1.537288 1.372618 L1.535497 1.363796 L1.535231 1.362518 L1.533353 1.353707 L1.533075 1.352434 L1.531111 1.343635 L1.530822 1.342366 L1.528771 1.333580 L1.528470 1.332316 L1.526333 1.323543 L1.526020 1.322284 L1.523797 1.313524 L1.523473 1.312270 L1.521164 1.303525 L1.520828 1.302277 L1.518434 1.293547 L1.518087 1.292303 L1.515607 1.283589 L1.515248 1.282351 L1.512683 1.273652 L1.512313 1.272420 L1.509662 1.263738 L1.509282 1.262512 L1.506546 1.253846 L1.506154 1.252627 L1.503334 1.243979 L1.502931 1.242766 L1.500026 1.234135 L1.499613 1.232929 L1.496623 1.224317 L1.496200 1.223117 L1.493125 1.214524 L1.492691 1.213330 L1.489532 1.204757 L1.489089 1.203571 L1.485846 1.195018 L1.485392 1.193838 L1.482065 1.185306 L1.481601 1.184133 L1.478191 1.175622 L1.477717 1.174457 L1.474223 1.165967 L1.473740 1.164809 L1.470163 1.156342 L1.469671 1.155192 L1.466010 1.146747 L1.465509 1.145604 L1.461765 1.137183 L1.461254 1.136047 L1.457429 1.127650 L1.456909 1.126522 L1.453001 1.118149 L1.452472 1.117030 L1.448482 1.108681 L1.447944 1.107569 L1.443872 1.099246 L1.443326 1.098143 L1.439172 1.089846 L1.438618 1.088750 L1.434383 1.080479 L1.433820 1.079392 L1.429504 1.071148 L1.428933 1.070069 L1.424536 1.061852 L1.423957 1.060781 L1.419479 1.052593 L1.418892 1.051530 L1.414335 1.043370 L1.413740 1.042316 L1.409103 1.034185 L1.408500 1.033140 L1.403783 1.025037 L1.403173 1.024001 L1.398377 1.015929 L1.397760 1.014901 L1.392884 1.006859 L1.392260 1.005840 L1.387305 0.997829 L1.386674 0.996818 L1.381641 0.988839 L1.381003 0.987837 L1.375892 0.979889 L1.375247 0.978896 L1.370058 0.970981 L1.369407 0.969997 L1.364140 0.962115 L1.363483 0.961139 L1.358139 0.953290 L1.357475 0.952324 L1.352054 0.944509 L1.351384 0.943552 L1.345887 0.935771 L1.345211 0.934822 L1.339638 0.927076 L1.338956 0.926137 L1.333306 0.918426 L1.332619 0.917496 L1.326894 0.909821 L1.326201 0.908900 L1.320401 0.901260 L1.319702 0.900348 L1.313827 0.892746 L1.313123 0.891843 L1.307174 0.884278 L1.306465 0.883384 L1.300441 0.875856 L1.299727 0.874971 L1.293630 0.867482 L1.292911 0.866606 L1.286740 0.859155 L1.286016 0.858288 L1.279773 0.850876 L1.279044 0.850019 L1.272729 0.842646 L1.271995 0.841798 L1.265607 0.834465 L1.264870 0.833626 L1.258410 0.826333 L1.257668 0.825503 L1.251136 0.818251 L1.250390 0.817430 L1.243788 0.810220 L1.243038 0.809407 L1.236365 0.802239 L1.235611 0.801435 L1.228868 0.794309 L1.228110 0.793515 L1.221297 0.786431 L1.220536 0.785645 L1.213653 0.778605 L1.212888 0.777828 L1.205937 0.770831 L1.205168 0.770063 L1.198149 0.763110 L1.197376 0.762351 L1.190289 0.755442 L1.189513 0.754692 L1.182358 0.747828 L1.181579 0.747087 L1.174357 0.740268 L1.173575 0.739535 L1.166286 0.732762 L1.165501 0.732038 L1.158146 0.725311 L1.157358 0.724596 L1.149937 0.717915 L1.149146 0.717209 L1.141660 0.710574 L1.140867 0.709877 L1.133315 0.703290 L1.132519 0.702601 L1.124903 0.696062 L1.124105 0.695382 L1.116425 0.688890 L1.115624 0.688219 L1.107881 0.681776 L1.107078 0.681113 L1.099271 0.674719 L1.098466 0.674064 L1.090597 0.667719 L1.089789 0.667073 L1.081858 0.660778 L1.081048 0.660140 L1.073056 0.653895 L1.072244 0.653266 L1.064190 0.647071 L1.063376 0.646450 L1.055262 0.640306 L1.054446 0.639693 L1.046272 0.633600 L1.045455 0.632996 L1.037221 0.626955 L1.036401 0.626358 L1.028109 0.620369 L1.027288 0.619781 L1.018936 0.613844 L1.018114 0.613263 L1.009704 0.607379 L1.008880 0.606807 L1.000413 0.600976 L0.999587 0.600411 L0.991063 0.594633 L0.990236 0.594077 L0.981656 0.588353 L0.980827 0.587805 L0.972191 0.582135 L0.971361 0.581594 L0.962670 0.575978 L0.961838 0.575446 L0.953092 0.569885 L0.952260 0.569360 L0.943459 0.563854 L0.942625 0.563337 L0.933771 0.557887 L0.932936 0.557377 L0.924028 0.551983 L0.923193 0.551481 L0.914232 0.546143 L0.913396 0.545648 L0.904383 0.540366 L0.903545 0.539880 L0.894481 0.534654 L0.893643 0.534175 L0.884527 0.529007 L0.883688 0.528535 L0.874522 0.523425 L0.873682 0.522960 L0.864467 0.517908 L0.863626 0.517450 L0.854361 0.512456 L0.853519 0.512006 L0.844206 0.507069 L0.843363 0.506627 L0.834001 0.501749 L0.833159 0.501314 L0.823749 0.496495 L0.822906 0.496067 L0.813449 0.491307 L0.812605 0.490886 L0.803102 0.486186 L0.802257 0.485772 L0.792709 0.481132 L0.791863 0.480725 L0.782269 0.476145 L0.781424 0.475745 L0.771785 0.471226 L0.770939 0.470832 L0.761256 0.466374 L0.760410 0.465987 L0.750684 0.461590 L0.749837 0.461210 L0.740068 0.456874 L0.739220 0.456501 L0.729409 0.452226 L0.728561 0.451860 L0.718708 0.447647 L0.717860 0.447288 L0.707966 0.443137 L0.707118 0.442784 L0.697184 0.438695 L0.696335 0.438349 L0.686361 0.434323 L0.685512 0.433984 L0.675498 0.430020 L0.674650 0.429687 L0.664597 0.425787 L0.663748 0.425461 L0.653658 0.421623 L0.652809 0.421304 L0.642681 0.417530 L0.641832 0.417217 L0.631667 0.413507 L0.630818 0.413200 L0.620618 0.409554 L0.619768 0.409253 L0.609532 0.405671 L0.608682 0.405377 L0.598411 0.401860 L0.597561 0.401572 L0.587257 0.398119 L0.586407 0.397838 L0.576068 0.394450 L0.575218 0.394174 L0.564846 0.390851 L0.563996 0.390582 L0.553593 0.387325 L0.552742 0.387061 L0.542307 0.383869 L0.541457 0.383612 L0.530990 0.380486 L0.530140 0.380235 L0.519643 0.377174 L0.518793 0.376929 L0.508267 0.373935 L0.507416 0.373696 L0.496861 0.370768 L0.496011 0.370535 L0.485426 0.367673 L0.484576 0.367446 L0.473964 0.364651 L0.473114 0.364430 L0.462475 0.361701 L0.461625 0.361486 L0.450960 0.358825 L0.450110 0.358615 L0.439419 0.356021 L0.438568 0.355818 L0.427852 0.353290 L0.427002 0.353093 L0.416261 0.350633 L0.415411 0.350441 L0.404647 0.348049 L0.403797 0.347863 L0.393009 0.345538 L0.392159 0.345358 L0.381349 0.343101 L0.380499 0.342927 L0.369667 0.340738 L0.368817 0.340569 L0.357964 0.338448 L0.357114 0.338285 L0.346241 0.336233 L0.345391 0.336075 L0.334497 0.334091 L0.333648 0.333939 L0.322735 0.332024 L0.321886 0.331878 L0.310955 0.330031 L0.310105 0.329890 L0.299156 0.328112 L0.298307 0.327977 L0.287341 0.326268 L0.286492 0.326138 L0.275509 0.324498 L0.274660 0.324374 L0.263662 0.322802 L0.262813 0.322684 L0.251799 0.321182 L0.250950 0.321069 L0.239922 0.319636 L0.239073 0.319528 L0.228032 0.318165 L0.227183 0.318063 L0.216128 0.316769 L0.215280 0.316672 L0.204213 0.315447 L0.203364 0.315356 L0.192285 0.314201 L0.191437 0.314115 L0.180347 0.313030 L0.179498 0.312950 L0.168398 0.311934 L0.167550 0.311859 L0.156440 0.310913 L0.155592 0.310844 L0.144473 0.309968 L0.143625 0.309903 L0.132498 0.309097 L0.131650 0.309038 L0.120515 0.308302 L0.119667 0.308249 L0.108526 0.307583 L0.107677 0.307535 L0.096530 0.306938 L0.095682 0.306896 L0.084529 0.306369 L0.083680 0.306332 L0.072523 0.305876 L0.071674 0.305844 L0.060512 0.305458 L0.059664 0.305431 L0.048499 0.305116 L0.047651 0.305094 L0.036483 0.304849 L0.035634 0.304833 L0.024464 0.304657 L0.023616 0.304646 L0.012445 0.304541 L0.011596 0.304536 L0.000424 0.304501 L0.000141 0.394500 L0.011314 0.394535 L0.011596 0.394537 L0.022768 0.394642 L0.023051 0.394646 L0.034221 0.394821 L0.034503 0.394827 L0.045671 0.395072 L0.045954 0.395080 L0.057119 0.395395 L0.057402 0.395404 L0.068564 0.395790 L0.068847 0.395801 L0.080005 0.396257 L0.080287 0.396269 L0.091440 0.396796 L0.091723 0.396810 L0.102870 0.397406 L0.103153 0.397422 L0.114294 0.398088 L0.114577 0.398106 L0.125711 0.398842 L0.125994 0.398862 L0.137121 0.399668 L0.137404 0.399690 L0.148522 0.400566 L0.148805 0.400589 L0.159915 0.401535 L0.160198 0.401560 L0.171297 0.402575 L0.171580 0.402602 L0.182670 0.403687 L0.182953 0.403716 L0.194031 0.404871 L0.194314 0.404901 L0.205381 0.406126 L0.205664 0.406158 L0.216719 0.407452 L0.217002 0.407486 L0.228043 0.408850 L0.228326 0.408886 L0.239354 0.410319 L0.239637 0.410356 L0.250650 0.411858 L0.250933 0.411898 L0.261932 0.413469 L0.262215 0.413510 L0.273197 0.415151 L0.273480 0.415194 L0.284446 0.416903 L0.284729 0.416948 L0.295678 0.418726 L0.295961 0.418773 L0.306893 0.420620 L0.307176 0.420669 L0.318088 0.422584 L0.318372 0.422635 L0.329265 0.424619 L0.329548 0.424671 L0.340422 0.426724 L0.340705 0.426778 L0.351559 0.428899 L0.351842 0.428955 L0.362674 0.431144 L0.362957 0.431202 L0.373767 0.433459 L0.374051 0.433519 L0.384839 0.435843 L0.385122 0.435905 L0.395886 0.438298 L0.396170 0.438362 L0.406911 0.440821 L0.407194 0.440887 L0.417910 0.443415 L0.418194 0.443482 L0.428885 0.446077 L0.429168 0.446147 L0.439834 0.448808 L0.440117 0.448880 L0.450756 0.451608 L0.451039 0.451682 L0.461651 0.454477 L0.461934 0.454553 L0.472519 0.457415 L0.472802 0.457493 L0.483358 0.460421 L0.483641 0.460500 L0.494167 0.463495 L0.494451 0.463577 L0.504948 0.466637 L0.505231 0.466721 L0.515698 0.469847 L0.515981 0.469933 L0.526416 0.473125 L0.526700 0.473213 L0.537104 0.476470 L0.537387 0.476560 L0.547758 0.479883 L0.548042 0.479975 L0.558380 0.483363 L0.558664 0.483456 L0.568969 0.486909 L0.569252 0.487005 L0.579523 0.490523 L0.579806 0.490621 L0.590042 0.494202 L0.590325 0.494303 L0.600525 0.497949 L0.600809 0.498051 L0.610973 0.501761 L0.611256 0.501865 L0.621384 0.505639 L0.621667 0.505746 L0.631757 0.509583 L0.632040 0.509692 L0.642092 0.513592 L0.642375 0.513703 L0.652389 0.517667 L0.652672 0.517780 L0.662646 0.521806 L0.662929 0.521921 L0.672863 0.526010 L0.673146 0.526128 L0.683040 0.530279 L0.683323 0.530399 L0.693176 0.534612 L0.693458 0.534734 L0.703270 0.539009 L0.703552 0.539133 L0.713321 0.543470 L0.713604 0.543596 L0.723330 0.547994 L0.723612 0.548123 L0.733295 0.552582 L0.733577 0.552713 L0.743216 0.557232 L0.743497 0.557365 L0.753091 0.561945 L0.753373 0.562081 L0.762922 0.566721 L0.763203 0.566859 L0.772706 0.571559 L0.772988 0.571699 L0.782444 0.576459 L0.782725 0.576602 L0.792135 0.581420 L0.792416 0.581565 L0.801778 0.586443 L0.802059 0.586591 L0.811372 0.591527 L0.811653 0.591677 L0.820918 0.596672 L0.821198 0.596824 L0.830414 0.601877 L0.830694 0.602032 L0.839859 0.607142 L0.840139 0.607299 L0.849254 0.612467 L0.849534 0.612627 L0.858598 0.617852 L0.858877 0.618015 L0.867890 0.623296 L0.868169 0.623461 L0.877129 0.628800 L0.877408 0.628967 L0.886316 0.634361 L0.886594 0.634531 L0.895449 0.639981 L0.895726 0.640154 L0.904527 0.645660 L0.904805 0.645835 L0.913551 0.651395 L0.913828 0.651573 L0.922520 0.657189 L0.922797 0.657369 L0.931433 0.663039 L0.931709 0.663222 L0.940289 0.668946 L0.940565 0.669131 L0.949089 0.674909 L0.949364 0.675097 L0.957831 0.680928 L0.958106 0.681119 L0.966515 0.687004 L0.966790 0.687197 L0.975141 0.693134 L0.975415 0.693330 L0.983707 0.699319 L0.983980 0.699518 L0.992214 0.705559 L0.992487 0.705761 L1.000661 0.711853 L1.000933 0.712058 L1.009047 0.718202 L1.009318 0.718409 L1.017372 0.724603 L1.017643 0.724813 L1.025635 0.731058 L1.025905 0.731271 L1.033836 0.737566 L1.034105 0.737781 L1.041974 0.744126 L1.042243 0.744344 L1.050049 0.750738 L1.050317 0.750959 L1.058060 0.757402 L1.058327 0.757626 L1.066007 0.764117 L1.066273 0.764344 L1.073889 0.770884 L1.074154 0.771113 L1.081706 0.777700 L1.081970 0.777933 L1.089457 0.784567 L1.089720 0.784802 L1.097141 0.791483 L1.097404 0.791722 L1.104759 0.798449 L1.105021 0.798690 L1.112310 0.805464 L1.112571 0.805708 L1.119793 0.812527 L1.120053 0.812774 L1.127208 0.819638 L1.127466 0.819888 L1.134554 0.826797 L1.134811 0.827050 L1.141831 0.834004 L1.142087 0.834260 L1.149038 0.841257 L1.149293 0.841516 L1.156176 0.848556 L1.156429 0.848818 L1.163242 0.855902 L1.163495 0.856167 L1.170238 0.863293 L1.170489 0.863561 L1.177162 0.870729 L1.177412 0.871000 L1.184015 0.878210 L1.184263 0.878484 L1.190795 0.885735 L1.191042 0.886012 L1.197502 0.893305 L1.197748 0.893584 L1.204136 0.900917 L1.204380 0.901200 L1.210696 0.908572 L1.210939 0.908858 L1.217183 0.916270 L1.217424 0.916559 L1.223594 0.924010 L1.223834 0.924302 L1.229931 0.931791 L1.230169 0.932086 L1.236193 0.939614 L1.236429 0.939912 L1.242378 0.947477 L1.242613 0.947778 L1.248488 0.955381 L1.248721 0.955685 L1.254521 0.963324 L1.254752 0.963631 L1.260477 0.971306 L1.260706 0.971616 L1.266355 0.979327 L1.266582 0.979640 L1.272156 0.987386 L1.272381 0.987702 L1.277878 0.995483 L1.278102 0.995802 L1.283523 1.003618 L1.283744 1.003940 L1.289088 1.011789 L1.289307 1.012114 L1.294573 1.019996 L1.294791 1.020324 L1.299980 1.028240 L1.300194 1.028571 L1.305306 1.036518 L1.305518 1.036852 L1.310551 1.044832 L1.310762 1.045168 L1.315716 1.053179 L1.315924 1.053519 L1.320800 1.061561 L1.321006 1.061904 L1.325802 1.069976 L1.326005 1.070321 L1.330723 1.078423 L1.330923 1.078772 L1.335561 1.086903 L1.335759 1.087254 L1.340317 1.095415 L1.340512 1.095769 L1.344990 1.103958 L1.345183 1.104315 L1.349579 1.112531 L1.349770 1.112891 L1.354086 1.121135 L1.354273 1.121497 L1.358508 1.129768 L1.358693 1.130133 L1.362847 1.138430 L1.363029 1.138798 L1.367101 1.147121 L1.367280 1.147492 L1.371270 1.155840 L1.371446 1.156214 L1.375354 1.164587 L1.375528 1.164963 L1.379353 1.173360 L1.379524 1.173738 L1.383267 1.182160 L1.383434 1.182541 L1.387094 1.190985 L1.387259 1.191369 L1.390836 1.199836 L1.390997 1.200222 L1.394491 1.208711 L1.394649 1.209100 L1.398059 1.217611 L1.398214 1.218002 L1.401541 1.226534 L1.401692 1.226927 L1.404935 1.235480 L1.405083 1.235876 L1.408242 1.244449 L1.408387 1.244847 L1.411462 1.253439 L1.411603 1.253839 L1.414593 1.262451 L1.414731 1.262853 L1.417636 1.271484 L1.417770 1.271888 L1.420591 1.280536 L1.420722 1.280943 L1.423458 1.289608 L1.423584 1.290017 L1.426235 1.298700 L1.426358 1.299110 L1.428924 1.307809 L1.429043 1.308222 L1.431523 1.316936 L1.431639 1.317351 L1.434033 1.326081 L1.434145 1.326497 L1.436454 1.335242 L1.436562 1.335660 L1.438785 1.344419 L1.438889 1.344839 L1.441026 1.353612 L1.441126 1.354033 L1.443177 1.362819 L1.443273 1.363242 L1.445237 1.372041 L1.445330 1.372466 L1.447207 1.381276 L1.447296 1.381702 L1.449087 1.390525 L1.449172 1.390952 L1.450876 1.399785 L1.450957 1.400214 L1.452574 1.409058 L1.452651 1.409488 L1.454182 1.418341 L1.454254 1.418773 L1.455698 1.427636 L1.455766 1.428068 L1.457123 1.436940 L1.457187 1.437373 L1.458456 1.446253 L1.458516 1.446688 L1.459699 1.455576 L1.459755 1.456011 L1.460850 1.464906 L1.460901 1.465343 L1.461909 1.474244 L1.461956 1.474681 L1.462877 1.483589 L1.462920 1.484027 L1.463753 1.492940 L1.463791 1.493379 L1.464537 1.502297 L1.464571 1.502736 L1.465229 1.511658 L1.465259 1.512098 L1.465829 1.521025 L1.465855 1.521465 L1.466038 1.524849 L1.472884 1.523956 L1.473370 1.523895 L1.482812 1.522768 L1.483294 1.522713 L1.492755 1.521687 L1.493234 1.521638 L1.502714 1.520712 L1.503189 1.520668 L1.512688 1.519842 L1.513158 1.519803 L1.522675 1.519076 L1.523142 1.519043 L1.532676 1.518414 L1.533139 1.518386 L1.542690 1.517855 L1.543149 1.517832 L1.552716 1.517397 L1.553171 1.517379 L1.562754 1.517041 L1.563204 1.517028 L1.572802 1.516786 L1.573249 1.516777 L1.582861 1.516629 L1.583303 1.516625 L1.592930 1.516572 L1.593368 1.516572 L1.603008 1.516613 L1.603441 1.516616 L1.613094 1.516750 L1.613523 1.516758 L1.623188 1.516985 L1.623613 1.516996 L1.633290 1.517314 L1.633710 1.517330 L1.643398 1.517739 L1.643814 1.517758 L1.653513 1.518258 L1.653924 1.518281 L1.663633 1.518870 L1.664040 1.518896 L1.673758 1.519574 L1.674160 1.519604 L1.683888 1.520370 L1.684286 1.520403 L1.694021 1.521257 L1.694415 1.521294 L1.704158 1.522234 L1.704547 1.522274 L1.714298 1.523301 L1.714683 1.523343 L1.724440 1.524456 L1.724821 1.524501 L1.734584 1.525699 L1.734960 1.525747 L1.744729 1.527029 L1.745101 1.527080 L1.754875 1.528446 L1.755242 1.528499 L1.765020 1.529948 L1.765384 1.530003 L1.775166 1.531534 L1.775525 1.531592 L1.785310 1.533205 L1.785665 1.533265 L1.795453 1.534959 L1.795804 1.535021 L1.805594 1.536795 L1.805940 1.536860 L1.815732 1.538714 L1.816075 1.538780 L1.825867 1.540713 L1.826206 1.540781 L1.835999 1.542792 L1.836334 1.542863 L1.846126 1.544952 L1.846457 1.545023 L1.856249 1.547189 L1.856576 1.547263 L1.866367 1.549505 L1.866690 1.549581 L1.876479 1.551899 L1.876798 1.551976 L1.886584 1.554369 L1.886900 1.554447 L1.896683 1.556914 L1.896995 1.556994 L1.906775 1.559535 L1.907083 1.559616 L1.916859 1.562231 L1.917164 1.562313 L1.926935 1.565000 L1.927236 1.565083 L1.937002 1.567841 L1.937299 1.567927 L1.947059 1.570756 L1.947353 1.570842 L1.957107 1.573741 L1.957398 1.573829 L1.967144 1.576798 L1.967432 1.576887 L1.977171 1.579925 L1.977455 1.580014 L1.987186 1.583121 L1.987467 1.583211 L1.997189 1.586386 L1.997467 1.586477 L2.007180 1.589718 L2.007455 1.589811 L2.017158 1.593118 L2.017430 1.593212 L2.027123 1.596585 L2.027391 1.596679 L2.037073 1.600117 L2.037339 1.600213 L2.047009 1.603715 L2.047272 1.603811 L2.056930 1.607377 L2.057190 1.607474 L2.066836 1.611103 L2.067093 1.611201 L2.076726 1.614892 L2.076980 1.614990 L2.086599 1.618743 L2.086850 1.618842 L2.096455 1.622656 L2.096703 1.622756 L2.106293 1.626630 L2.106539 1.626731 L2.116114 1.630665 L2.116357 1.630766 L2.125915 1.634759 L2.126156 1.634860 L2.135698 1.638912 L2.135936 1.639014 L2.145461 1.643123 L2.145697 1.643225 L2.155204 1.647391 L2.155438 1.647495 L2.164926 1.651717 L2.165157 1.651821 L2.174627 1.656099 L2.174856 1.656203 L2.184307 1.660536 L2.184533 1.660641 L2.193964 1.665028 L2.194188 1.665134 L2.203598 1.669575 L2.203820 1.669680 L2.213209 1.674174 L2.213429 1.674281 L2.222796 1.678827 L2.223014 1.678934 L2.232359 1.683532 L2.232575 1.683639 L2.241897 1.688288 L2.242112 1.688395 L2.251410 1.693095 L2.251622 1.693203 L2.260897 1.697952 L2.261107 1.698060 L2.270358 1.702859 L2.270566 1.702967 L2.279791 1.707814 L2.279998 1.707923 L2.289197 1.712817 L2.289402 1.712927 L2.298575 1.717868 L2.298779 1.717978 L2.307925 1.722966 L2.308127 1.723076 L2.317246 1.728109 L2.317446 1.728220 L2.326537 1.733298 L2.326735 1.733410 L2.335798 1.738532 L2.335994 1.738644 L2.345028 1.743810 L2.345223 1.743922 L2.354227 1.749131 L2.354421 1.749244 L2.363395 1.754495 L2.363587 1.754609 L2.372530 1.759902 L2.372721 1.760015 L2.381633 1.765349 L2.381822 1.765463 L2.390702 1.770838 L2.390890 1.770952 L2.399738 1.776366 L2.399925 1.776481 L2.408739 1.781934 L2.408925 1.782050 L2.417706 1.787541 L2.417890 1.787657 L2.426637 1.793186 L2.426820 1.793302 L2.435532 1.798869 L2.435714 1.798985 L2.444391 1.804588 L2.444572 1.804705 L2.453213 1.810343 L2.453393 1.810461 L2.461998 1.816134 L2.462176 1.816253 L2.470744 1.821960 L2.470921 1.822079 L2.479452 1.827820 L2.479628 1.827939 L2.488120 1.833714 L2.488296 1.833834 L2.496750 1.839640 L2.496924 1.839761 L2.505339 1.845599 L2.505512 1.845720 L2.513887 1.851589 L2.514060 1.851711 L2.522394 1.857610 L2.522566 1.857733 L2.530859 1.863662 L2.531031 1.863785 L2.539282 1.869743 L2.539453 1.869867 L2.547663 1.875854 L2.547832 1.875978 L2.555999 1.881992 L2.556169 1.882117 L2.564293 1.888158 L2.564461 1.888284 L2.572541 1.894352 L2.572709 1.894479 L2.580745 1.900572 L2.580912 1.900699 L2.588903 1.906817 L2.589070 1.906946 L2.597015 1.913088 L2.597181 1.913217 L2.605081 1.919383 L2.605246 1.919513 L2.613099 1.925702 L2.613264 1.925833 L2.621070 1.932045 L2.621235 1.932176 L2.628993 1.938410 L2.629157 1.938542 L2.636867 1.944796 L2.637031 1.944930 L2.644692 1.951205 L2.644855 1.951339 L2.652467 1.957633 L2.652630 1.957769 L2.660191 1.964082 L2.660354 1.964219 L2.667865 1.970550 L2.668028 1.970688 L2.675488 1.977037 L2.675650 1.977177 L2.683058 1.983543 L2.683221 1.983683 L2.690576 1.990065 L2.690739 1.990207 L2.698042 1.996605 L2.698204 1.996748 L2.705453 2.003161 L2.705615 2.003305 L2.712811 2.009732 L2.712973 2.009877 L2.720114 2.016319 L2.720276 2.016465 L2.727362 2.022919 L2.727524 2.023068 L2.734554 2.029534 L2.734716 2.029684 L2.741690 2.036162 L2.741852 2.036313 L2.748769 2.042802 L2.748931 2.042955 L2.755791 2.049454 L2.755954 2.049609 L2.762756 2.056118 L2.762918 2.056274 L2.769662 2.062792 L2.769824 2.062950 L2.776509 2.069476 L2.776671 2.069636 L2.783296 2.076170 L2.783459 2.076331 L2.790024 2.082872 L2.790187 2.083036 L2.796691 2.089583 L2.796854 2.089748 L2.803297 2.096301 L2.803461 2.096469 L2.809842 2.103027 L2.810006 2.103196 L2.816324 2.109759 L2.816489 2.109931 L2.822744 2.116497 L2.822909 2.116671 L2.829101 2.123240 L2.829266 2.123416 L2.835394 2.129987 L2.835560 2.130166 L2.841623 2.136739 L2.841789 2.136921 L2.847786 2.143495 L2.847953 2.143678 L2.853885 2.150253 L2.854053 2.150439 L2.859918 2.157013 L2.860086 2.157203 L2.865884 2.163776 L2.866053 2.163968 L2.871784 2.170539 L2.871953 2.170734 L2.877616 2.177303 L2.877786 2.177502 L2.883380 2.184068 L2.883550 2.184269 L2.889075 2.190831 L2.889247 2.191036 L2.894702 2.197594 L2.894874 2.197802 L2.900258 2.204355 L2.900431 2.204567 L2.905745 2.211114 L2.905919 2.211329 L2.911161 2.217870 L2.911335 2.218089 L2.916506 2.224623 L2.916681 2.224846 L2.921778 2.231373 L2.921955 2.231600 L2.926979 2.238118 L2.927156 2.238349 L2.932107 2.244858 L2.932285 2.245093 L2.937161 2.251593 L2.937340 2.251833 L2.942141 2.258322 L2.942321 2.258566 L2.947047 2.265044 L2.947227 2.265294 L2.951877 2.271760 L2.952059 2.272015 L2.956632 2.278469 L2.956815 2.278728 L2.961311 2.285169 L2.961495 2.285435 L2.965913 2.291862 L2.966098 2.292133 L2.970438 2.298545 L2.970623 2.298822 L2.974884 2.305220 L2.975071 2.305502 L2.979253 2.311885 L2.979441 2.312173 L2.983542 2.318539 L2.983731 2.318835 L2.987752 2.325183 L2.987942 2.325485 L2.991882 2.331817 L2.992072 2.332125 L2.995930 2.338438 L2.996122 2.338754 L2.999898 2.345048 L3.000000 2.345220 L3.000102 2.345048 L3.003878 2.338754 L3.004070 2.338438 L3.007928 2.332125 L3.008118 2.331817 L3.012058 2.325485 L3.012248 2.325183 L3.016269 2.318835 L3.016458 2.318539 L3.020559 2.312173 L3.020747 2.311885 L3.024929 2.305502 L3.025116 2.305220 L3.029377 2.298822 L3.029562 2.298545 L3.033902 2.292133 L3.034087 2.291862 L3.038505 2.285435 L3.038689 2.285169 L3.043185 2.278728 L3.043368 2.278469 L3.047941 2.272015 L3.048123 2.271760 L3.052773 2.265294 L3.052953 2.265044 L3.057679 2.258566 L3.057859 2.258322 L3.062660 2.251833 L3.062839 2.251593 L3.067715 2.245093 L3.067893 2.244858 L3.072844 2.238349 L3.073021 2.238118 L3.078045 2.231600 L3.078222 2.231373 L3.083319 2.224846 L3.083494 2.224623 L3.088665 2.218089 L3.088839 2.217870 L3.094081 2.211329 L3.094255 2.211114 L3.099569 2.204567 L3.099742 2.204355 L3.105126 2.197802 L3.105298 2.197594 L3.110753 2.191036 L3.110925 2.190831 L3.116450 2.184269 L3.116620 2.184068 L3.122214 2.177502 L3.122384 2.177303 L3.128047 2.170734 L3.128216 2.170539 L3.133947 2.163968 L3.134116 2.163776 L3.139914 2.157203 L3.140082 2.157013 L3.145947 2.150439 L3.146115 2.150253 L3.152047 2.143678 L3.152214 2.143495 L3.158211 2.136921 L3.158377 2.136739 L3.164440 2.130166 L3.164606 2.129987 L3.170734 2.123416 L3.170899 2.123240 L3.177091 2.116671 L3.177256 2.116497 L3.183511 2.109931 L3.183676 2.109759 L3.189994 2.103196 L3.190158 2.103027 L3.196539 2.096469 L3.196703 2.096301 L3.203146 2.089748 L3.203309 2.089583 L3.209813 2.083036 L3.209976 2.082872 L3.216541 2.076331 L3.216704 2.076170 L3.223329 2.069636 L3.223491 2.069476 L3.230176 2.062950 L3.230338 2.062792 L3.237082 2.056274 L3.237244 2.056118 L3.244046 2.049609 L3.244209 2.049454 L3.251069 2.042955 L3.251231 2.042802 L3.258148 2.036313 L3.258310 2.036162 L3.265284 2.029684 L3.265446 2.029534 L3.272476 2.023068 L3.272638 2.022919 L3.279724 2.016465 L3.279886 2.016319 L3.287027 2.009877 L3.287189 2.009732 L3.294385 2.003305 L3.294547 2.003161 L3.301796 1.996748 L3.301958 1.996605 L3.309261 1.990207 L3.309424 1.990065 L3.316779 1.983683 L3.316942 1.983543 L3.324350 1.977177 L3.324512 1.977037 L3.331972 1.970688 L3.332135 1.970550 L3.339646 1.964219 L3.339809 1.964082 L3.347370 1.957769 L3.347533 1.957633 L3.355145 1.951339 L3.355308 1.951205 L3.362969 1.944930 L3.363133 1.944796 L3.370843 1.938542 L3.371007 1.938410 L3.378765 1.932176 L3.378930 1.932045 L3.386736 1.925833 L3.386901 1.925702 L3.394754 1.919513 L3.394919 1.919383 L3.402819 1.913217 L3.402985 1.913088 L3.410930 1.906946 L3.411097 1.906817 L3.419088 1.900699 L3.419255 1.900572 L3.427291 1.894479 L3.427459 1.894352 L3.435539 1.888284 L3.435707 1.888158 L3.443831 1.882117 L3.444001 1.881992 L3.452168 1.875978 L3.452337 1.875854 L3.460547 1.869867 L3.460718 1.869743 L3.468969 1.863785 L3.469141 1.863662 L3.477434 1.857733 L3.477606 1.857610 L3.485940 1.851711 L3.486113 1.851589 L3.494488 1.845720 L3.494661 1.845599 L3.503076 1.839761 L3.503250 1.839640 L3.511704 1.833834 L3.511880 1.833714 L3.520372 1.827939 L3.520548 1.827820 L3.529079 1.822079 L3.529256 1.821960 L3.537824 1.816253 L3.538002 1.816134 L3.546607 1.810461 L3.546787 1.810343 L3.555428 1.804705 L3.555609 1.804588 L3.564286 1.798985 L3.564468 1.798869 L3.573180 1.793302 L3.573363 1.793186 L3.582110 1.787657 L3.582294 1.787541 L3.591075 1.782050 L3.591261 1.781934 L3.600075 1.776481 L3.600262 1.776366 L3.609110 1.770952 L3.609298 1.770838 L3.618178 1.765463 L3.618367 1.765349 L3.627279 1.760015 L3.627470 1.759902 L3.636413 1.754609 L3.636605 1.754495 L3.645579 1.749244 L3.645773 1.749131 L3.654777 1.743922 L3.654972 1.743810 L3.664006 1.738644 L3.664202 1.738532 L3.673265 1.733410 L3.673463 1.733298 L3.682554 1.728220 L3.682754 1.728109 L3.691873 1.723076 L3.692075 1.722966 L3.701221 1.717978 L3.701425 1.717868 L3.710598 1.712927 L3.710803 1.712817 L3.720002 1.707923 L3.720209 1.707814 L3.729434 1.702967 L3.729642 1.702859 L3.738893 1.698060 L3.739103 1.697952 L3.748378 1.693203 L3.748590 1.693095 L3.757888 1.688395 L3.758103 1.688288 L3.767425 1.683639 L3.767641 1.683532 L3.776986 1.678934 L3.777204 1.678827 L3.786571 1.674281 L3.786791 1.674174 L3.796180 1.669680 L3.796402 1.669575 L3.805812 1.665134 L3.806036 1.665028 L3.815467 1.660641 L3.815693 1.660536 L3.825144 1.656203 L3.825373 1.656099 L3.834843 1.651821 L3.835074 1.651717 L3.844562 1.647495 L3.844796 1.647391 L3.854303 1.643225 L3.854539 1.643123 L3.864064 1.639014 L3.864302 1.638912 L3.873844 1.634860 L3.874085 1.634759 L3.883643 1.630766 L3.883886 1.630665 L3.893461 1.626731 L3.893707 1.626630 L3.903297 1.622756 L3.903545 1.622656 L3.913150 1.618842 L3.913401 1.618743 L3.923020 1.614990 L3.923274 1.614892 L3.932907 1.611201 L3.933164 1.611103 L3.942810 1.607474 L3.943070 1.607377 L3.952728 1.603811 L3.952991 1.603715 L3.962661 1.600213 L3.962927 1.600117 L3.972609 1.596679 L3.972877 1.596585 L3.982570 1.593212 L3.982842 1.593118 L3.992545 1.589811 L3.992820 1.589718 L4.002533 1.586477 L4.002811 1.586386 L4.012533 1.583211 L4.012814 1.583121 L4.022545 1.580014 L4.022829 1.579925 L4.032568 1.576887 L4.032856 1.576798 L4.042602 1.573829 L4.042893 1.573741 L4.052647 1.570842 L4.052941 1.570756 L4.062701 1.567927 L4.062998 1.567841 L4.072764 1.565083 L4.073065 1.565000 L4.082836 1.562313 L4.083141 1.562231 L4.092917 1.559616 L4.093225 1.559535 L4.103005 1.556994 L4.103317 1.556914 L4.113100 1.554447 L4.113416 1.554369 L4.123202 1.551976 L4.123521 1.551899 L4.133310 1.549581 L4.133633 1.549505 L4.143424 1.547263 L4.143751 1.547189 L4.153543 1.545023 L4.153874 1.544952 L4.163666 1.542863 L4.164001 1.542792 L4.173794 1.540781 L4.174133 1.540713 L4.183925 1.538780 L4.184268 1.538714 L4.194060 1.536860 L4.194406 1.536795 L4.204196 1.535021 L4.204547 1.534959 L4.214335 1.533265 L4.214690 1.533205 L4.224475 1.531592 L4.224834 1.531534 L4.234616 1.530003 L4.234980 1.529948 L4.244758 1.528499 L4.245125 1.528446 L4.254899 1.527080 L4.255271 1.527029 L4.265040 1.525747 L4.265416 1.525699 L4.275179 1.524501 L4.275560 1.524456 L4.285317 1.523343 L4.285702 1.523301 L4.295453 1.522274 L4.295842 1.522234 L4.305585 1.521294 L4.305979 1.521257 L4.315714 1.520403 L4.316112 1.520370 L4.325840 1.519604 L4.326242 1.519574 L4.335960 1.518896 L4.336367 1.518870 L4.346076 1.518281 L4.346487 1.518258 L4.356186 1.517758 L4.356602 1.517739 L4.366290 1.517330 L4.366710 1.517314 L4.376387 1.516996 L4.376812 1.516985 L4.386477 1.516758 L4.386906 1.516750 L4.396559 1.516616 L4.396992 1.516613 L4.406632 1.516572 L4.407070 1.516572 L4.416697 1.516625 L4.417139 1.516629 L4.426751 1.516777 L4.427198 1.516786 L4.436796 1.517028 L4.437246 1.517041 L4.446829 1.517379 L4.447284 1.517397 L4.456851 1.517832 L4.457310 1.517855 L4.466861 1.518386 L4.467324 1.518414 L4.476858 1.519043 L4.477325 1.519076 L4.486842 1.519803 L4.487312 1.519842 L4.496811 1.520668 L4.497286 1.520712 L4.506766 1.521638 L4.507245 1.521687 L4.516706 1.522713 L4.517188 1.522768 L4.526630 1.523895 L4.527116 1.523956 L4.533962 1.524849 L4.534145 1.521465 L4.534171 1.521025 L4.534741 1.512098 L4.534771 1.511658 L4.535429 1.502736 L4.535463 1.502297 L4.536209 1.493379 L4.536247 1.492940 L4.537080 1.484027 L4.537123 1.483589 L4.538044 1.474681 L4.538091 1.474244 L4.539099 1.465343 L4.539150 1.464906 L4.540245 1.456011 L4.540301 1.455576 L4.541484 1.446688 L4.541544 1.446253 L4.542813 1.437373 L4.542877 1.436940 L4.544234 1.428068 L4.544302 1.427636 L4.545746 1.418773 L4.545818 1.418341 L4.547349 1.409488 L4.547426 1.409058 L4.549043 1.400214 L4.549124 1.399785 L4.550828 1.390952 L4.550913 1.390525 L4.552704 1.381702 L4.552793 1.381276 L4.554670 1.372466 L4.554763 1.372041 L4.556727 1.363242 L4.556823 1.362819 L4.558874 1.354033 L4.558974 1.353612 L4.561111 1.344839 L4.561215 1.344419 L4.563438 1.335660 L4.563546 1.335242 L4.565855 1.326497 L4.565967 1.326081 L4.568361 1.317351 L4.568477 1.316936 L4.570957 1.308222 L4.571076 1.307809 L4.573642 1.299110 L4.573765 1.298700 L4.576416 1.290017 L4.576542 1.289608 L4.579278 1.280943 L4.579409 1.280536 L4.582230 1.271888 L4.582364 1.271484 L4.585269 1.262853 L4.585407 1.262451 L4.588397 1.253839 L4.588538 1.253439 L4.591613 1.244847 L4.591758 1.244449 L4.594917 1.235876 L4.595065 1.235480 L4.598308 1.226927 L4.598459 1.226534 L4.601786 1.218002 L4.601941 1.217611 L4.605351 1.209100 L4.605509 1.208711 L4.609003 1.200222 L4.609164 1.199836 L4.612741 1.191369 L4.612906 1.190985 L4.616566 1.182541 L4.616733 1.182160 L4.620476 1.173738 L4.620647 1.173360 L4.624472 1.164963 L4.624646 1.164587 L4.628554 1.156214 L4.628730 1.155840 L4.632720 1.147492 L4.632899 1.147121 L4.636971 1.138798 L4.637153 1.138430 L4.641307 1.130133 L4.641492 1.129768 L4.645727 1.121497 L4.645914 1.121135 L4.650230 1.112891 L4.650421 1.112531 L4.654817 1.104315 L4.655010 1.103958 L4.659488 1.095769 L4.659683 1.095415 L4.664241 1.087254 L4.664439 1.086903 L4.669077 1.078772 L4.669277 1.078423 L4.673995 1.070321 L4.674198 1.069976 L4.678994 1.061904 L4.679200 1.061561 L4.684076 1.053519 L4.684284 1.053179 L4.689238 1.045168 L4.689449 1.044832 L4.694482 1.036852 L4.694694 1.036518 L4.699806 1.028571 L4.700020 1.028240 L4.705209 1.020324 L4.705427 1.019996 L4.710693 1.012114 L4.710912 1.011789 L4.716256 1.003940 L4.716477 1.003618 L4.721898 0.995802 L4.722122 0.995483 L4.727619 0.987702 L4.727844 0.987386 L4.733418 0.979640 L4.733645 0.979327 L4.739294 0.971616 L4.739523 0.971306 L4.745248 0.963631 L4.745479 0.963324 L4.751279 0.955685 L4.751512 0.955381 L4.757387 0.947778 L4.757622 0.947477 L4.763571 0.939912 L4.763807 0.939614 L4.769831 0.932086 L4.770069 0.931791 L4.776166 0.924302 L4.776406 0.924010 L4.782576 0.916559 L4.782817 0.916270 L4.789061 0.908858 L4.789304 0.908572 L4.795620 0.901200 L4.795864 0.900917 L4.802252 0.893584 L4.802498 0.893305 L4.808958 0.886012 L4.809205 0.885735 L4.815737 0.878484 L4.815985 0.878210 L4.822588 0.871000 L4.822838 0.870729 L4.829511 0.863561 L4.829762 0.863293 L4.836505 0.856167 L4.836758 0.855902 L4.843571 0.848818 L4.843824 0.848556 L4.850707 0.841516 L4.850962 0.841257 L4.857913 0.834260 L4.858169 0.834004 L4.865189 0.827050 L4.865446 0.826797 L4.872534 0.819888 L4.872792 0.819638 L4.879947 0.812774 L4.880207 0.812527 L4.887429 0.805708 L4.887690 0.805464 L4.894979 0.798690 L4.895241 0.798449 L4.902596 0.791722 L4.902859 0.791483 L4.910280 0.784802 L4.910543 0.784567 L4.918030 0.777933 L4.918294 0.777700 L4.925846 0.771113 L4.926111 0.770884 L4.933727 0.764344 L4.933993 0.764117 L4.941673 0.757626 L4.941940 0.757402 L4.949683 0.750959 L4.949951 0.750738 L4.957757 0.744344 L4.958026 0.744126 L4.965895 0.737781 L4.966164 0.737566 L4.974095 0.731271 L4.974365 0.731058 L4.982357 0.724813 L4.982628 0.724603 L4.990682 0.718409 L4.990953 0.718202 L4.999067 0.712058 L4.999339 0.711853 L5.007513 0.705761 L5.007786 0.705559 L5.016020 0.699518 L5.016293 0.699319 L5.024585 0.693330 L5.024859 0.693134 L5.033210 0.687197 L5.033485 0.687004 L5.041894 0.681119 L5.042169 0.680928 L5.050636 0.675097 L5.050911 0.674909 L5.059435 0.669131 L5.059711 0.668946 L5.068291 0.663222 L5.068567 0.663039 L5.077203 0.657369 L5.077480 0.657189 L5.086172 0.651573 L5.086449 0.651395 L5.095195 0.645835 L5.095473 0.645660 L5.104274 0.640154 L5.104551 0.639981 L5.113406 0.634531 L5.113684 0.634361 L5.122592 0.628967 L5.122871 0.628800 L5.131831 0.623461 L5.132110 0.623296 L5.141123 0.618015 L5.141402 0.617852 L5.150466 0.612627 L5.150746 0.612467 L5.159861 0.607299 L5.160141 0.607142 L5.169306 0.602032 L5.169586 0.601877 L5.178802 0.596824 L5.179082 0.596672 L5.188347 0.591677 L5.188628 0.591527 L5.197941 0.586591 L5.198222 0.586443 L5.207584 0.581565 L5.207865 0.581420 L5.217275 0.576602 L5.217556 0.576459 L5.227012 0.571699 L5.227294 0.571559 L5.236797 0.566859 L5.237078 0.566721 L5.246627 0.562081 L5.246909 0.561945 L5.256503 0.557365 L5.256784 0.557232 L5.266423 0.552713 L5.266705 0.552582 L5.276388 0.548123 L5.276670 0.547994 L5.286396 0.543596 L5.286679 0.543470 L5.296448 0.539133 L5.296730 0.539009 L5.306542 0.534734 L5.306824 0.534612 L5.316677 0.530399 L5.316960 0.530279 L5.326854 0.526128 L5.327137 0.526010 L5.337071 0.521921 L5.337354 0.521806 L5.347328 0.517780 L5.347611 0.517667 L5.357625 0.513703 L5.357908 0.513592 L5.367960 0.509692 L5.368243 0.509583 L5.378333 0.505746 L5.378616 0.505639 L5.388744 0.501865 L5.389027 0.501761 L5.399191 0.498051 L5.399475 0.497949 L5.409675 0.494303 L5.409958 0.494202 L5.420194 0.490621 L5.420477 0.490523 L5.430748 0.487005 L5.431031 0.486909 L5.441336 0.483456 L5.441620 0.483363 L5.451958 0.479975 L5.452242 0.479883 L5.462613 0.476560 L5.462896 0.476470 L5.473300 0.473213 L5.473584 0.473125 L5.484019 0.469933 L5.484302 0.469847 L5.494769 0.466721 L5.495052 0.466637 L5.505549 0.463577 L5.505833 0.463495 L5.516359 0.460500 L5.516642 0.460421 L5.527198 0.457493 L5.527481 0.457415 L5.538066 0.454553 L5.538349 0.454477 L5.548961 0.451682 L5.549244 0.451608 L5.559883 0.448880 L5.560166 0.448808 L5.570832 0.446147 L5.571115 0.446077 L5.581806 0.443482 L5.582090 0.443415 L5.592806 0.440887 L5.593089 0.440821 L5.603830 0.438362 L5.604114 0.438298 L5.614878 0.435905 L5.615161 0.435843 L5.625949 0.433519 L5.626233 0.433459 L5.637043 0.431202 L5.637326 0.431144 L5.648158 0.428955 L5.648441 0.428899 L5.659295 0.426778 L5.659578 0.426724 L5.670452 0.424671 L5.670735 0.424619 L5.681628 0.422635 L5.681912 0.422584 L5.692824 0.420669 L5.693107 0.420620 L5.704039 0.418773 L5.704322 0.418726 L5.715271 0.416948 L5.715554 0.416903 L5.726520 0.415194 L5.726803 0.415151 L5.737785 0.413510 L5.738068 0.413469 L5.749067 0.411898 L5.749350 0.411858 L5.760363 0.410356 L5.760646 0.410319 L5.771674 0.408886 L5.771957 0.408850 L5.782998 0.407486 L5.783281 0.407452 L5.794336 0.406158 L5.794619 0.406126 L5.805686 0.404901 L5.805969 0.404871 L5.817047 0.403716 L5.817330 0.403687 L5.828420 0.402602 L5.828703 0.402575 L5.839802 0.401560 L5.840085 0.401535 L5.851195 0.400589 L5.851478 0.400566 L5.862596 0.399690 L5.862879 0.399668 L5.874006 0.398862 L5.874289 0.398842 L5.885423 0.398106 L5.885706 0.398088 L5.896847 0.397422 L5.897130 0.397406 L5.908277 0.396810 L5.908560 0.396796 L5.919713 0.396269 L5.919995 0.396257 L5.931153 0.395801 L5.931436 0.395790 L5.942598 0.395404 L5.942881 0.395395 L5.954046 0.395080 L5.954329 0.395072 L5.965497 0.394827 L5.965779 0.394821 L5.976949 0.394646 L5.977232 0.394642 L5.988404 0.394537 L5.988686 0.394535 L5.999859 0.394500 L6.000000 0.439500 L5.999576 0.304501 L5.988404 0.304536 Z\nM0.964450 2.035550 C0.985664 2.438600 0.678072 2.682552 0.402301 2.597699 C0.317448 2.321928 0.561400 2.014336 0.964450 2.035550 Z\nM1.123550 2.035550 C1.526600 2.014336 1.770552 2.321928 1.685699 2.597699 C1.409928 2.682552 1.102336 2.438600 1.123550 2.035550 Z\nM0.964450 1.876450 C0.561400 1.897664 0.317448 1.590072 0.402301 1.314301 C0.678072 1.229448 0.985664 1.473400 0.964450 1.876450 Z\nM5.035550 2.035550 C5.014336 2.438600 5.321928 2.682552 5.597699 2.597699 C5.682552 2.321928 5.438600 2.014336 5.035550 2.035550 Z\nM4.876450 2.035550 C4.473400 2.014336 4.229448 2.321928 4.314301 2.597699 C4.590072 2.682552 4.897664 2.438600 4.876450 2.035550 Z\nM5.035550 1.876450 C5.438600 1.897664 5.682552 1.590072 5.597699 1.314301 C5.321928 1.229448 5.014336 1.473400 5.035550 1.876450 Z"/>\n  <path d="M0 3.5 H6" fill="none" stroke="currentColor"/>\n</svg>\n';

  // assets/punctuation/normal-ideographic-full-stop.svg
  var normal_ideographic_full_stop_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M625 306Q625 260 592 227Q558 194 512 194Q465 194 432 226Q400 259 400 306Q400 352 432 385Q465 418 512 418Q558 418 592 385Q625 352 625 306ZM583 306Q583 335 562 355Q542 376 513 376Q483 376 463 355Q443 335 443 306Q443 277 463 257Q483 236 513 236Q542 236 562 257Q583 277 583 306Z" transform="translate(-400 418) scale(1 -1)" fill="currentColor"/>\n</svg>\n';

  // assets/punctuation/normal-ideographic-comma.svg
  var normal_ideographic_comma_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 202.083 225">\n  <path d="M587 260Q587 236 574 220Q562 203 541 203Q507 203 488 269Q468 345 416 381Q393 397 393 400Q393 419 411 419Q422 419 459 405Q495 392 510 383Q587 338 587 260Z" transform="scale(1.041667) translate(-393 419) scale(1 -1)" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/outlined-circle.svg
  var outlined_circle_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M625 306Q625 260 592 227Q558 194 512 194Q465 194 432 226Q400 259 400 306Q400 352 432 385Q465 418 512 418Q558 418 592 385Q625 352 625 306ZM583 306Q583 335 562 355Q542 376 513 376Q483 376 463 355Q443 335 443 306Q443 277 463 257Q483 236 513 236Q542 236 562 257Q583 277 583 306Z" transform="translate(-400 418) scale(1 -1)" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/filled-circle.svg
  var filled_circle_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M625 306Q625 260 592 227Q558 194 512 194Q465 194 432 226Q400 259 400 306Q400 352 432 385Q465 418 512 418Q558 418 592 385Q625 352 625 306Z" transform="translate(-400 418) scale(1 -1)" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/filled-sesame.svg
  var filled_sesame_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 202.083 225">\n  <path d="M587 260Q587 236 574 220Q562 203 541 203Q507 203 488 269Q468 345 416 381Q393 397 393 400Q393 419 411 419Q422 419 459 405Q495 392 510 383Q587 338 587 260Z" transform="scale(1.041667) translate(-393 419) scale(1 -1)" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/outlined-sesame.svg
  var outlined_sesame_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 202.083 225">\n  <path d="M587 260Q587 236 574 220Q562 203 541 203Q507 203 488 269Q468 345 416 381Q393 397 393 400Q393 419 411 419Q422 419 459 405Q495 392 510 383Q587 338 587 260Z" transform="scale(1.041667) translate(-393 419) scale(1 -1)" fill="none" stroke="currentColor" stroke-width="42" stroke-linejoin="round"/>\n</svg>\n';

  // assets/annotations/fisheye.svg
  var fisheye_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <circle cx="112.5" cy="112" r="95" fill="none" stroke="currentColor" stroke-width="24"/>\n  <circle cx="112.5" cy="112" r="46" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/bullseye.svg
  var bullseye_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <circle cx="112.5" cy="112" r="95" fill="none" stroke="currentColor" stroke-width="22"/>\n  <circle cx="112.5" cy="112" r="46" fill="none" stroke="currentColor" stroke-width="22"/>\n</svg>\n';

  // assets/annotations/filled-triangle.svg
  var filled_triangle_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <polygon points="112.5,14 217.5,206 7.5,206" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/outlined-triangle.svg
  var outlined_triangle_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <polygon points="112.5,24 204,192 21,192" fill="none" stroke="currentColor" stroke-width="32" stroke-linejoin="round"/>\n</svg>\n';

  // assets/annotations/outlined-diamond.svg
  var outlined_diamond_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M112.5,4 L220.5,112 L112.5,220 L4.5,112 Z M112.5,55 L55.5,112 L112.5,169 L169.5,112 Z" fill-rule="evenodd" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/filled-diamond.svg
  var filled_diamond_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <polygon points="112.5,4 220.5,112 112.5,220 4.5,112" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/outlined-square.svg
  var outlined_square_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M20.5,20 H204.5 V204 H20.5 Z M56.5,56 V168 H168.5 V56 Z" fill-rule="evenodd" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/filled-square.svg
  var filled_square_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <rect x="20.5" y="20" width="184" height="184" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/half-filled-left.svg
  var half_filled_left_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M112.5,0 A112,112 0 1,0 112.5,224 A112,112 0 1,0 112.5,0 Z M112.5,42 A70,70 0 0,1 112.5,182 Z" fill-rule="evenodd" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/half-filled-right.svg
  var half_filled_right_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M112.5,0 A112,112 0 1,0 112.5,224 A112,112 0 1,0 112.5,0 Z M112.5,42 A70,70 0 0,0 112.5,182 Z" fill-rule="evenodd" fill="currentColor"/>\n</svg>\n';

  // assets/annotations/half-circle-left.svg
  var half_circle_left_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M112.5,21 A91,91 0 0,0 112.5,203" fill="none" stroke="currentColor" stroke-width="42" stroke-linecap="round"/>\n</svg>\n';

  // assets/annotations/half-circle-right.svg
  var half_circle_right_default = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 225 224">\n  <path d="M112.5,21 A91,91 0 0,1 112.5,203" fill="none" stroke="currentColor" stroke-width="42" stroke-linecap="round"/>\n</svg>\n';

  // engine/scene/assets.js
  function parseSvgAsset(svg, unitsPerEm = 1024) {
    const match = svg.match(/<svg\b[^>]*viewBox="([^"]+)"[^>]*>([\s\S]*?)<\/svg>/u);
    const [, , viewBoxWidth, viewBoxHeight] = match[1].trim().split(/\s+/u).map(Number);
    return { unitsPerEm, viewBoxWidth, viewBoxHeight, innerMarkup: match[2].trim() };
  }
  var FONT_ASSET_CONFIG = {
    full: {
      browserFamily: "HalfRow Ouyang",
      exportFamily: "HalfRow Ouyang Export"
    },
    half: {
      browserFamily: "HalfRow Fangsong",
      exportFamily: "HalfRow Fangsong Export"
    }
  };
  var FULL_PUNCTUATION_ASSETS = {
    "\u3002": parseSvgAsset(normal_ideographic_full_stop_default),
    "\u3001": parseSvgAsset(normal_ideographic_comma_default)
  };
  var PUNCTUATION_ASSET_CONFIG = {
    full: FULL_PUNCTUATION_ASSETS,
    half: FULL_PUNCTUATION_ASSETS
  };
  function getTokenCjkFamily(kind, useExportFamily = false) {
    const familyConfig = kind === "half" ? FONT_ASSET_CONFIG.half : FONT_ASSET_CONFIG.full;
    return useExportFamily ? familyConfig.exportFamily : familyConfig.browserFamily;
  }
  var ANNOTATION_ASSET_CONFIG = {
    "outlined-circle": parseSvgAsset(outlined_circle_default),
    "filled-circle": parseSvgAsset(filled_circle_default),
    "filled-sesame": parseSvgAsset(filled_sesame_default),
    "outlined-sesame": parseSvgAsset(outlined_sesame_default),
    fisheye: parseSvgAsset(fisheye_default),
    bullseye: parseSvgAsset(bullseye_default),
    "filled-triangle": parseSvgAsset(filled_triangle_default),
    "outlined-triangle": parseSvgAsset(outlined_triangle_default),
    "outlined-diamond": parseSvgAsset(outlined_diamond_default),
    "filled-diamond": parseSvgAsset(filled_diamond_default),
    "outlined-square": parseSvgAsset(outlined_square_default),
    "filled-square": parseSvgAsset(filled_square_default),
    "half-filled-left": parseSvgAsset(half_filled_left_default),
    "half-filled-right": parseSvgAsset(half_filled_right_default),
    "half-circle-left": parseSvgAsset(half_circle_left_default),
    "half-circle-right": parseSvgAsset(half_circle_right_default)
  };
  function getAnnotationAsset(type) {
    const normalized = normalizeAnnotationType(type);
    return normalized ? ANNOTATION_ASSET_CONFIG[normalized] ?? null : null;
  }

  // engine/scene/decorations/banxin.js
  function parseFishTailAsset(svg) {
    const match = svg.match(/<svg\b[^>]*viewBox="([^"]+)"[^>]*>([\s\S]*?)<\/svg>/u);
    const [, , width, height] = match[1].trim().split(/\s+/u).map(Number);
    return { width, height, markup: match[2].trim() };
  }
  var fishTailAssets = {
    black: parseFishTailAsset(black_fishtail_default),
    flower: parseFishTailAsset(flower_fishtail_default),
    "flower-solid": parseFishTailAsset(flower_fishtail_default)
  };
  function getFishTailHeight(width, typeOrSpec, context = createLayoutContext(), fishtailStyles = null) {
    if (typeof typeOrSpec === "string" && LEGACY_FISHTAIL_NAMES.has(typeOrSpec)) {
      const asset = fishTailAssets[typeOrSpec];
      return width * (asset.height / asset.width);
    }
    const spec = resolveFishtailSpec(typeOrSpec, fishtailStyles);
    if (!spec) return 0;
    const geom = computeParametricFishtail(spec, width, context.frame.dividerStrokeWidth);
    return width * (geom.viewHeight / CANONICAL_WIDTH);
  }
  function resolveXiangbiWidth(xiangbi, banxinWidth, context) {
    if (!xiangbi || xiangbi.style === "none") return 0;
    if (xiangbi.style === "thin") return context.frame.dividerStrokeWidth;
    if (Number.isFinite(xiangbi.width)) return Math.min(banxinWidth * 0.95, xiangbi.width);
    if (!xiangbi.widthRef) return banxinWidth * 0.25;
    if (xiangbi.widthRef.target === "banxin.width") {
      return banxinWidth * xiangbi.widthRef.factor;
    }
    return Math.min(banxinWidth * 0.95, context.frame.outerStrokeWidth * xiangbi.widthRef.factor);
  }
  function normalizeBanxinPart(part = {}) {
    function normalizeTextSlot(slot) {
      if (typeof slot === "string") {
        return {
          text: slot,
          valign: "center",
          spacing: "em",
          step: 0
        };
      }
      return {
        text: typeof slot?.text === "string" ? slot.text : "",
        valign: slot?.valign === "top" || slot?.valign === "bottom" ? slot.valign : "center",
        spacing: slot?.spacing === "bounds" || slot?.spacing === "metrics" ? slot.spacing : "em",
        step: Number.isFinite(slot?.step) ? slot.step : 0
      };
    }
    return {
      tail: typeof part.tail === "string" ? part.tail : part.tail && typeof part.tail === "object" ? structuredClone(part.tail) : "none",
      xiangbi: part.xiangbi && typeof part.xiangbi === "object" ? {
        style: typeof part.xiangbi.style === "string" ? part.xiangbi.style : "none",
        ...Number.isFinite(part.xiangbi.width) ? { width: part.xiangbi.width } : {},
        ...part.xiangbi.widthRef ? { widthRef: { ...part.xiangbi.widthRef } } : {}
      } : { style: "none" },
      full: normalizeTextSlot(part.full),
      both: normalizeTextSlot(part.both),
      left: normalizeTextSlot(part.left),
      right: normalizeTextSlot(part.right)
    };
  }
  function normalizeBanxinSetup(setup = null) {
    const fallbackParts = DEFAULT_BANXIN_SETUP.parts.map((part) => normalizeBanxinPart(part));
    if (!setup) {
      return {
        ratios: [...DEFAULT_BANXIN_SETUP.ratios],
        parts: fallbackParts
      };
    }
    const ratios = Array.isArray(setup.ratios) && setup.ratios.length ? setup.ratios.map((value) => Number(value)).filter((value) => Number.isFinite(value) && value > 0) : [...DEFAULT_BANXIN_SETUP.ratios];
    const partCount = Math.max(1, Math.min(5, ratios.length || fallbackParts.length));
    const sourceParts = Array.isArray(setup.parts) ? setup.parts : [];
    const parts = Array.from({ length: partCount }, (_value, index) => normalizeBanxinPart(sourceParts[index] ?? fallbackParts[index] ?? {}));
    return {
      ...setup.text ? { text: setup.text } : {},
      ...setup.fishtailStyles ? { fishtailStyles: setup.fishtailStyles } : {},
      ratios: ratios.slice(0, partCount),
      parts
    };
  }
  function parseTailSpec(tailSpec) {
    if (!tailSpec || tailSpec === "none") {
      return {
        top: false,
        bottom: false
      };
    }
    if (typeof tailSpec === "object") {
      return {
        top: tailSpec.top ?? false,
        bottom: tailSpec.bottom ?? false
      };
    }
    const spec = String(tailSpec).trim();
    if (!spec || spec === "none") {
      return {
        top: false,
        bottom: false
      };
    }
    const flags = {
      top: false,
      bottom: false
    };
    const parts = spec.split(",").map((part) => part.trim()).filter(Boolean);
    for (const part of parts) {
      const match = part.match(/^(top|bottom):([\p{L}_][\p{L}\p{N}_-]*)$/u);
      if (match) {
        flags[match[1]] = match[2];
      }
    }
    return flags;
  }
  function filterTextCharacters(text) {
    return Array.from(String(text || "")).filter((character) => !/[\s\r\n\t]/u.test(character));
  }
  function createColumnEntries(characters, x, top, height, style, slotOrValign = "center", context = null, boundsOptions = null) {
    if (!characters.length || height <= 0) {
      return [];
    }
    const slot = typeof slotOrValign === "string" ? { valign: slotOrValign, spacing: "em", step: 0 } : slotOrValign ?? { valign: "center", spacing: "em", step: 0 };
    const valign = slot.valign ?? "center";
    const spacing = slot.spacing ?? "em";
    const gap = style.fontSize * (slot.step ?? 0);
    if (spacing === "bounds" || spacing === "metrics") {
      const kind = style.className === "banxin-text-half" ? "half" : "full";
      const fontName = style.font || (context ? getTokenTextFont(context, kind) : null);
      const metricRatios = spacing === "metrics" ? resolveVerticalMetricHeights(characters.join(""), fontName, boundsOptions?.fontBounds) : null;
      const items = characters.map((character, index) => {
        if (spacing === "metrics") {
          return {
            char: character,
            charHeight: (metricRatios && metricRatios[index] != null ? metricRatios[index] : 1) * style.fontSize,
            boundsMidRatio: null
          };
        }
        const eff = resolveEffectiveVerticalBounds(
          character,
          fontName,
          boundsOptions?.fontDefinitions,
          boundsOptions?.fontBounds
        );
        return {
          char: character,
          charHeight: eff ? eff.heightRatio * style.fontSize : style.fontSize,
          boundsMidRatio: eff ? eff.midRatio : null
        };
      });
      const totalHeight = items.reduce((sum, item) => sum + item.charHeight, 0) + gap * (items.length - 1);
      const blockHeight2 = Math.min(height, totalHeight);
      let yCur = valign === "top" ? top : valign === "bottom" ? top + (height - blockHeight2) : top + (height - blockHeight2) / 2;
      return items.map((item) => {
        const charTop = yCur;
        const y = yCur + item.charHeight / 2;
        yCur += item.charHeight + gap;
        return {
          char: item.char,
          x,
          y,
          top: charTop,
          spacing,
          ...item.boundsMidRatio != null ? { boundsMidRatio: item.boundsMidRatio } : {},
          ...style
        };
      });
    }
    const step = style.fontSize + gap;
    const blockHeight = Math.min(height, style.fontSize + step * (characters.length - 1));
    const startTop = valign === "top" ? top : valign === "bottom" ? top + (height - blockHeight) : top + (height - blockHeight) / 2;
    return characters.map((character, index) => ({
      char: character,
      x,
      y: startTop + style.fontSize / 2 + index * step,
      spacing: "em",
      ...style
    }));
  }
  function createPartTextEntries(part, exportMode, context, boundsOptions = null) {
    const width = part.width;
    const bodyTop = part.bodyTop;
    const bodyHeight = part.bodyHeight;
    const fullStyle = {
      fontFamily: exportMode ? getTokenCjkFamily("full", true) : FONT_ASSET_CONFIG.full.browserFamily,
      font: part.styles?.full?.font,
      fontSize: part.styles?.full?.size ?? getBaseTokenFontSize(context, "full", true),
      fontWeight: context.token.fullCjkFontWeight,
      scaleX: 1,
      className: "banxin-text-full"
    };
    const halfStyle = {
      fontFamily: exportMode ? getTokenCjkFamily("half", true) : FONT_ASSET_CONFIG.half.browserFamily,
      font: part.styles?.half?.font,
      fontSize: part.styles?.half?.size ?? getBaseTokenFontSize(context, "half", true),
      fontWeight: context.token.halfCjkFontWeight,
      scaleX: context.token.halfCjkScaleX,
      className: "banxin-text-half"
    };
    if (part.text.full.text) {
      return createColumnEntries(
        filterTextCharacters(part.text.full.text),
        width / 2,
        bodyTop,
        bodyHeight,
        fullStyle,
        part.text.full,
        context,
        boundsOptions
      );
    }
    const isThickXiangbi = part.xiangbi?.style === "thick" && part.xiangbiRect;
    const spareWidth = isThickXiangbi ? (width - part.xiangbiRect.width) / 2 : 0;
    const rightCenterX = isThickXiangbi ? width - spareWidth / 2 : width * 0.75;
    const leftCenterX = isThickXiangbi ? spareWidth / 2 : width * 0.25;
    if (part.text.both.text) {
      const characters = filterTextCharacters(part.text.both.text);
      const rightCount = Math.ceil(characters.length / 2);
      return [
        ...createColumnEntries(characters.slice(0, rightCount), rightCenterX, bodyTop, bodyHeight, halfStyle, part.text.both, context, boundsOptions),
        ...createColumnEntries(characters.slice(rightCount), leftCenterX, bodyTop, bodyHeight, halfStyle, part.text.both, context, boundsOptions)
      ];
    }
    return [
      ...createColumnEntries(filterTextCharacters(part.text.right.text), rightCenterX, bodyTop, bodyHeight, halfStyle, part.text.right, context, boundsOptions),
      ...createColumnEntries(filterTextCharacters(part.text.left.text), leftCenterX, bodyTop, bodyHeight, halfStyle, part.text.left, context, boundsOptions)
    ];
  }
  function getBanxinLayout(box, context = createLayoutContext(), boundsOptions = null) {
    const setup = normalizeBanxinSetup(box.setup);
    const totalUnits = setup.ratios.reduce((sum, value) => sum + value, 0);
    const parts = [];
    let currentTop = 0;
    for (let index = 0; index < setup.ratios.length; index += 1) {
      const isLast = index === setup.ratios.length - 1;
      const height = isLast ? box.height - currentTop : box.height * (setup.ratios[index] / totalUnits);
      const tail = parseTailSpec(setup.parts[index]?.tail);
      const xiangbi = setup.parts[index]?.xiangbi ?? { style: "none" };
      const fishtailStyles = setup.fishtailStyles ?? null;
      const topTailHeight = tail.top ? getFishTailHeight(box.width, tail.top, context, fishtailStyles) : 0;
      const bottomTailHeight = tail.bottom ? getFishTailHeight(box.width, tail.bottom, context, fishtailStyles) : 0;
      const bodyTop = currentTop + topTailHeight;
      const bodyHeight = Math.max(height - topTailHeight - bottomTailHeight, 0);
      const xiangbiWidth = resolveXiangbiWidth(xiangbi, box.width, context);
      const xiangbiRect = xiangbiWidth > 0 && bodyHeight > 0 ? {
        left: (box.width - xiangbiWidth) / 2,
        top: bodyTop,
        width: xiangbiWidth,
        height: bodyHeight
      } : null;
      const part = {
        index,
        top: currentTop,
        height,
        width: box.width,
        bodyTop,
        bodyHeight,
        ...setup.text ? { styles: setup.text } : {},
        tail,
        xiangbi,
        xiangbiRect,
        text: {
          full: setup.parts[index]?.full ?? { text: "", valign: "center" },
          both: setup.parts[index]?.both ?? { text: "", valign: "center" },
          left: setup.parts[index]?.left ?? { text: "", valign: "center" },
          right: setup.parts[index]?.right ?? { text: "", valign: "center" }
        },
        fishTails: {
          top: tail.top ? {
            left: 0,
            top: currentTop,
            width: box.width,
            height: topTailHeight,
            type: tail.top,
            flipped: false,
            ...fishtailStyles ? { fishtailStyles } : {}
          } : null,
          bottom: tail.bottom ? {
            left: 0,
            top: currentTop + height - bottomTailHeight,
            width: box.width,
            height: bottomTailHeight,
            type: tail.bottom,
            flipped: true,
            ...fishtailStyles ? { fishtailStyles } : {}
          } : null
        }
      };
      part.textEntries = createPartTextEntries(part, false, context, boundsOptions);
      parts.push(part);
      currentTop += height;
    }
    return {
      ...box,
      setup,
      parts
    };
  }
  function getBanxinTextEntries(layout, exportMode = false, context = createLayoutContext(), boundsOptions = null) {
    return layout.parts.flatMap((part) => exportMode ? createPartTextEntries(part, true, context, boundsOptions) : part.textEntries);
  }
  function createFishTailSvgMarkup(box, flipped = false, type = "black", context = createLayoutContext(), fishtailStyles = null) {
    if (typeof type === "string" && LEGACY_FISHTAIL_NAMES.has(type)) {
      const asset = fishTailAssets[type];
      const scaleX = box.width / asset.width;
      const scaleY = box.height / asset.height;
      const strokeWidth = context.frame.dividerStrokeWidth / scaleY;
      const markup = type === "flower" || type === "flower-solid" ? asset.markup.replace(
        /<path[^>]*data-divider-contour="true" d="([^"]+)"\/>/u,
        (_, originalPath) => {
          const { body, band } = createFlowerContourPath(strokeWidth);
          const petals = type === "flower" ? originalPath.slice(originalPath.indexOf("\n")) : "";
          return `<path fill="currentColor" fill-rule="evenodd" data-divider-contour="true" d="${body} ${petals}"/>
<path fill="currentColor" fill-rule="nonzero" data-divider-band="true" d="${band}"/>`;
        }
      ) : asset.markup;
      const offset = 0.5 * scaleY;
      const top = box.top + (flipped ? offset : box.height - offset);
      return `
<g color="${context.frame.ruleColor ?? THEME_CONFIG.frame}" stroke-width="${strokeWidth}"
   transform="translate(${box.left} ${top}) scale(${scaleX} ${flipped ? scaleY : -scaleY})">
  ${markup}
</g>
`.trim();
    }
    const resolvedStyles = fishtailStyles ?? box.fishtailStyles ?? null;
    const spec = resolveFishtailSpec(type, resolvedStyles);
    if (!spec) return "";
    const scale = box.width / CANONICAL_WIDTH;
    const geom = computeParametricFishtail(spec, box.width, context.frame.dividerStrokeWidth);
    const anchorY = flipped ? box.top + box.height - geom.viewMaxY * scale : box.top + geom.viewMaxY * scale;
    return `
<g color="${context.frame.ruleColor ?? THEME_CONFIG.frame}" stroke-width="${geom.strokeWidth}"
   transform="translate(${box.left} ${anchorY}) scale(${scale} ${flipped ? scale : -scale})">
  ${geom.markup}
</g>
`.trim();
  }

  // engine/scene/decorations/labels.js
  function getResolvedLabel(placement, resolvedLabels) {
    if (resolvedLabels?.has(placement.label)) {
      return resolvedLabels.get(placement.label);
    }
    if (placement.token?.content) {
      return placement.token.content;
    }
    return String(placement.label);
  }

  // engine/scene/primitives.js
  var FRONTEND_ROOT_URL = new URL("../../", "file:///woodblock/engine/scene/primitives.js");
  var TRAILING_MARK_ASSET_CACHE = /* @__PURE__ */ new Map();
  function getTrailingMarkAsset(kind, mark) {
    const key = `${kind}:${mark}`;
    if (TRAILING_MARK_ASSET_CACHE.has(key)) {
      return TRAILING_MARK_ASSET_CACHE.get(key);
    }
    const config = PUNCTUATION_ASSET_CONFIG[kind]?.[mark] ?? null;
    const resolved = config ? { ...config, url: new URL(config.path, FRONTEND_ROOT_URL).href } : null;
    TRAILING_MARK_ASSET_CACHE.set(key, resolved);
    return resolved;
  }
  function createScenePrimitives(context, segmentCharCounts = /* @__PURE__ */ new Map()) {
    const { grid: G, frame: F, token: T } = context;
    const getBaseTokenFontSize2 = (kind, cjk, variant) => getBaseTokenFontSize(context, kind, cjk, variant);
    const getTokenTextFont2 = (kind, variant) => getTokenTextFont(context, kind, variant);
    const getPlacementBoxMetrics2 = (borderColumns, major, row) => getPlacementBoxMetrics(context, borderColumns, major, row);
    const majorColumnToLeftIndex2 = (major) => majorColumnToLeftIndex(context, major);
    const rightColumnToLeftIndex2 = (col) => rightColumnToLeftIndex(context, col);
    const resolvedSvgCache = /* @__PURE__ */ new Map();
    function resolveAssetMarkup(asset, color) {
      let byColor = resolvedSvgCache.get(asset);
      if (!byColor) {
        byColor = /* @__PURE__ */ new Map();
        resolvedSvgCache.set(asset, byColor);
      }
      let markup = byColor.get(color);
      if (markup === void 0) {
        markup = asset.innerMarkup.replaceAll("currentColor", color);
        byColor.set(color, markup);
      }
      return markup;
    }
    const group = (children, x = 0, y = 0, name = "") => ({
      type: "group",
      name,
      transform: [1, 0, 0, 1, x, y],
      children
    });
    const rect = (x, y, width, height, fill, stroke = "none", strokeWidth = 0) => ({
      type: "rect",
      x,
      y,
      width,
      height,
      fill,
      stroke,
      strokeWidth
    });
    const line = (x1, y1, x2, y2, stroke, strokeWidth) => ({
      type: "line",
      x1,
      y1,
      x2,
      y2,
      stroke,
      strokeWidth
    });
    const fontFor = (kind, name, variant = "normal") => name || getTokenTextFont2(kind, variant);
    function text(value, x, y, size, font, extra = {}) {
      return {
        type: "text",
        text: String(value),
        x,
        y,
        size,
        font,
        fill: THEME_CONFIG.plainTextFill,
        features: {},
        direction: "ltr",
        placement: "cell",
        pdfWritingMode: "vertical",
        availableWidth: null,
        opticalCorrection: false,
        ...extra
      };
    }
    function border(columns) {
      const d = getBorderDrawingData(columns, F.borderGap, {
        showDividers: F.showDividers,
        borderStyle: F.borderStyle,
        outerStrokeWidth: F.outerStrokeWidth,
        dividerStrokeWidth: F.dividerStrokeWidth
      });
      const sorted = [...columns].sort((a, b) => a.x - b.x);
      let innerPath = "";
      if (sorted.length) {
        const round = (v) => Math.round(v * 1e9) / 1e9;
        const rightEdge = (i) => {
          const c = sorted[i];
          const raw = c.x + c.width;
          const next = sorted[i + 1];
          return next && Math.abs(raw - next.x) < 1e-9 ? round(next.x) : round(raw);
        };
        const pts = [`M ${round(sorted[0].x)} ${round(sorted[0].top)}`];
        for (let i = 0; i < sorted.length; i += 1) {
          const c = sorted[i];
          pts.push(`L ${round(c.x)} ${round(c.top)}`, `L ${rightEdge(i)} ${round(c.top)}`);
        }
        for (let i = sorted.length - 1; i >= 0; i -= 1) {
          const c = sorted[i];
          const bottom = round(c.top + c.height);
          pts.push(`L ${rightEdge(i)} ${bottom}`, `L ${round(c.x)} ${bottom}`);
        }
        pts.push("Z");
        innerPath = pts.join(" ");
      }
      return [
        ...d.lines.map(
          (v) => line(
            v.x1,
            v.y1,
            v.x2,
            v.y2,
            F.ruleColor ?? THEME_CONFIG.frame,
            F.dividerStrokeWidth
          )
        ),
        ...innerPath ? [
          {
            type: "path",
            d: innerPath,
            fill: "none",
            stroke: F.ruleColor ?? THEME_CONFIG.frame,
            strokeWidth: F.dividerStrokeWidth
          }
        ] : [],
        ...d.path ? [
          {
            type: "path",
            d: d.path,
            fill: "none",
            stroke: F.ruleColor ?? THEME_CONFIG.frame,
            strokeWidth: F.outerStrokeWidth
          }
        ] : []
      ];
    }
    function marks(values, kind, box, variant) {
      if (!values?.length) return [];
      const scoped = box.textStyle?.[kind];
      const showPunctuation = scoped?.punctuation?.display ?? (kind === "full" ? T.fullPunctuationDisplay : T.halfPunctuationDisplay);
      if (!showPunctuation) return [];
      const centerX = box.left + box.width * (scoped?.punctuation?.x ?? (kind === "full" ? T.fullPunctuationXRatio : T.halfPunctuationXRatio));
      const punctuationSizeRatio = scoped?.punctuation?.size ?? (kind === "full" ? T.fullPunctuationSizeRatio : T.halfPunctuationSizeRatio);
      const children = values.map((mark) => {
        const asset = getTrailingMarkAsset(kind, mark), size = (scoped?.[variant]?.size ?? getBaseTokenFontSize2(kind, true, variant)) * punctuationSizeRatio;
        if (asset)
          return {
            type: "svg",
            copyText: mark,
            x: 0,
            y: 0,
            width: asset.viewBoxWidth / (asset.unitsPerEm || 1024) * size,
            height: asset.viewBoxHeight / (asset.unitsPerEm || 1024) * size,
            viewBox: [0, 0, asset.viewBoxWidth, asset.viewBoxHeight],
            markup: resolveAssetMarkup(asset, THEME_CONFIG.frame)
          };
        return text(mark, 0, 0, size, fontFor(kind, scoped?.[variant]?.font, variant), {
          placement: "trailing",
          fill: THEME_CONFIG.frame
        });
      });
      const punctuationYRatio = scoped?.punctuation?.y ?? (kind === "full" ? T.fullPunctuationYRatio : T.halfPunctuationYRatio);
      return [
        {
          type: "group",
          name: "trailing-marks",
          markAnchor: {
            centerX,
            bottom: box.top + box.height * punctuationYRatio,
            gap: T.trailingMarkGap
          },
          children
        }
      ];
    }
    function token(model, options, labels, isTitle = false) {
      const kind = model.kind, variant = model.sizeVariant ?? "normal";
      const value = isTitle ? getResolvedLabel(model.placement, labels) : model.label;
      const cjk = options.displayOptions?.randomChinese || isCjkText(value);
      const scopedKind = model.textStyle?.[kind];
      const scoped = scopedKind?.[variant];
      const base = scoped?.size ?? getBaseTokenFontSize2(kind, cjk, variant);
      const size = scoped?.size ?? (isTitle ? Number.isFinite(model.pointSizePt) ? model.pointSizePt : base * model.scale : base);
      const padding = F.dualcolPadding ?? 1, gap = F.dualcolGap ?? 2 * padding;
      const w = kind === "full" ? model.width : model.width - padding - gap / 2;
      if (w <= 0) throw new Error("Double-column spacing leaves no positive text width in this title column.");
      const h = model.height;
      const offset = kind === "full" ? 0 : (model.side === "right" ? 1 : -1) * (gap - 2 * padding) / 4;
      const x = model.left + (model.width - w) / 2 + offset, y = model.top + (model.height - h) / 2;
      const out = [];
      if (!options.plainText) {
        out.push(rect(x, y, w, h, kind === "full" ? THEME_CONFIG.fullFill : THEME_CONFIG.halfFill));
      }
      if (options.debug) {
        const cellHeight = model.cellHeight ?? model.height;
        const outline = rect(
          model.left,
          model.top + (model.height - cellHeight) / 2,
          model.width,
          cellHeight,
          "none",
          THEME_CONFIG.frame,
          0.5
        );
        outline.name = "cell-debug";
        out.push(outline);
      }
      const tokenAnns = getTokenAnnotations(model);
      let hasFilledBox = false;
      if (tokenAnns.length > 0) {
        const leftStack = [];
        const rightStack = [];
        for (const ann of tokenAnns) {
          if (ann.type?.startsWith("filled-") && ann.type?.endsWith("-box")) {
            hasFilledBox = true;
          }
          if (isContinuousLineAnnotation(ann.type) || ann.type.endsWith("-box")) continue;
          if (ann.type === "meipi-label" && ann.label) {
            const annotationSizeRatio = scopedKind?.annotation?.size ?? (kind === "full" ? T.fullAnnotationSizeRatio : T.halfAnnotationSizeRatio);
            const annotationXRatio = ann.center ? 0.5 : scopedKind?.annotation?.rightx ?? scopedKind?.annotation?.x ?? (kind === "full" ? T.fullAnnotationXRatio : T.halfAnnotationXRatio);
            const annotationYRatio = ann.center ? 0.5 : scopedKind?.annotation?.y ?? (kind === "full" ? T.fullAnnotationYRatio : T.halfAnnotationYRatio);
            const labelSize = size * annotationSizeRatio * 0.44;
            const labelX = model.left + model.width * annotationXRatio;
            const labelY = model.top + (model.height - labelSize) * annotationYRatio + labelSize * 0.5;
            out.push(
              text(
                ann.label,
                labelX,
                labelY,
                labelSize,
                fontFor(kind, scoped?.font ?? model.font, variant),
                {
                  fill: ann.color || "#7c1823",
                  baselineMode: "svg-middle"
                }
              )
            );
            continue;
          }
          const asset = getAnnotationAsset(ann.type);
          if (asset) {
            const annotationSizeRatio = scopedKind?.annotation?.size ?? (kind === "full" ? T.fullAnnotationSizeRatio : T.halfAnnotationSizeRatio);
            const centerSizeRatio = scopedKind?.annotation?.centersize ?? (kind === "full" ? T.fullAnnotationCenterSizeRatio : T.halfAnnotationCenterSizeRatio);
            const centerOpacity = scopedKind?.annotation?.centeropacity ?? (kind === "full" ? T.fullAnnotationCenterOpacity : T.halfAnnotationCenterOpacity);
            const cornerCfg = scopedKind?.annotation?.corner;
            const cornerSizeRatio = cornerCfg?.size ?? (kind === "full" ? T.fullAnnotationCornerSizeRatio : T.halfAnnotationCornerSizeRatio);
            const markScale = ann.center ? Math.min(
              model.height * centerSizeRatio / asset.viewBoxHeight,
              model.width * centerSizeRatio / asset.viewBoxWidth
            ) : size * annotationSizeRatio * (ann.corner ? cornerSizeRatio : 1) / (asset.unitsPerEm || 1024);
            const markW = asset.viewBoxWidth * markScale;
            const markH = asset.viewBoxHeight * markScale;
            const resolvedMarkup = resolveAssetMarkup(asset, ann.color || (F.ruleColor ?? THEME_CONFIG.frame));
            if (ann.center || ann.corner) {
              let centerX;
              let markY;
              if (ann.corner) {
                const specX = cornerCfg?.x ?? (kind === "full" ? T.fullAnnotationCornerX : T.halfAnnotationCornerX);
                const specY = cornerCfg?.y ?? (kind === "full" ? T.fullAnnotationCornerY : T.halfAnnotationCornerY);
                const dx = specX.mode === "ratio" ? model.width * specX.value : specX.value;
                const dy = specY.mode === "ratio" ? model.height * specY.value : specY.value;
                const isLeft = ann.corner === "bl" || ann.corner === "tl";
                const isTop = ann.corner === "tl" || ann.corner === "tr";
                centerX = model.left + model.width / 2 + (isLeft ? -dx : dx);
                markY = model.top + model.height / 2 + (isTop ? -dy : dy) - markH / 2;
              } else {
                centerX = model.left + model.width * 0.5;
                markY = model.top + (model.height - markH) * 0.5;
              }
              out.push({
                type: "svg",
                x: centerX - markW / 2,
                y: markY,
                width: markW,
                height: markH,
                viewBox: [0, 0, asset.viewBoxWidth, asset.viewBoxHeight],
                markup: ann.center && centerOpacity < 1 ? `<g opacity="${centerOpacity}">${resolvedMarkup}</g>` : resolvedMarkup
              });
            } else if (ann.side === "left") {
              leftStack.push({ markW, markH, asset, resolvedMarkup });
            } else {
              rightStack.push({ markW, markH, asset, resolvedMarkup });
            }
          }
        }
        if (leftStack.length > 0 || rightStack.length > 0) {
          const annotationYRatio = scopedKind?.annotation?.y ?? (kind === "full" ? T.fullAnnotationYRatio : T.halfAnnotationYRatio);
          const stackMode = scopedKind?.annotation?.stack ?? (kind === "full" ? T.fullAnnotationStack : T.halfAnnotationStack);
          const stackGap = scopedKind?.annotation?.stackgap ?? (kind === "full" ? T.fullAnnotationStackGap : T.halfAnnotationStackGap);
          const emitStack = (side, items) => {
            const annotationXRatio = side === "left" ? scopedKind?.annotation?.leftx ?? (kind === "full" ? T.fullAnnotationLeftXRatio : T.halfAnnotationLeftXRatio) : scopedKind?.annotation?.rightx ?? scopedKind?.annotation?.x ?? (kind === "full" ? T.fullAnnotationXRatio : T.halfAnnotationXRatio);
            const centerX = model.left + model.width * annotationXRatio;
            let cursorY;
            if (items.length === 1 || stackMode === "below") {
              cursorY = model.top + (model.height - items[0].markH) * annotationYRatio;
            } else {
              let totalH = (items.length - 1) * stackGap;
              for (let i = 0; i < items.length; i += 1) totalH += items[i].markH;
              cursorY = model.top + (model.height - totalH) * annotationYRatio;
            }
            for (let i = 0; i < items.length; i += 1) {
              const item = items[i];
              out.push({
                type: "svg",
                x: centerX - item.markW / 2,
                y: cursorY,
                width: item.markW,
                height: item.markH,
                viewBox: [0, 0, item.asset.viewBoxWidth, item.asset.viewBoxHeight],
                markup: item.resolvedMarkup
              });
              cursorY += item.markH + stackGap;
            }
          };
          if (leftStack.length > 0) emitStack("left", leftStack);
          if (rightStack.length > 0) emitStack("right", rightStack);
        }
      }
      const textOpts = {
        availableWidth: w,
        opticalCorrection: !!cjk && model.spacing !== "metrics",
        fill: hasFilledBox ? "#ffffff" : options.plainText ? THEME_CONFIG.plainTextFill : THEME_CONFIG.tokenTextFill,
        shadow: options.plainText ? null : { fill: THEME_CONFIG.tokenTextShadow, dy: T.textShadowOffsetY },
        baselineMode: model.spacing === "bounds" && model.boundsMidRatio != null ? "bounds-center" : isTitle ? "svg-middle" : "linebox",
        source: model.source ?? { token: model.placement?.label ?? null }
      };
      if (model.spacing === "metrics") {
        textOpts.direction = "ttb";
        textOpts.features = { vpal: 1, vkrn: 1 };
      }
      if (model.spacing === "bounds" && model.boundsMidRatio != null) {
        textOpts.boundsMidRatio = model.boundsMidRatio;
      }
      const primaryTextNode = text(
        value,
        model.left + model.width / 2 + offset,
        model.spacing === "metrics" ? model.top : model.top + model.height / 2,
        size,
        fontFor(kind, scoped?.font ?? model.font, variant),
        textOpts
      );
      out.push(primaryTextNode);
      const trailingMarkValues = isTitle ? model.placement?.token?.trailingMarks : model.trailingMarks;
      if (trailingMarkValues?.length) {
        const markGroups = marks(trailingMarkValues, kind, model, variant);
        if (markGroups.length) {
          let suffix = "";
          for (let i = 0; i < markGroups.length; i += 1) {
            const mg = markGroups[i];
            out.push(mg);
            const mgChildren = mg.children;
            if (mgChildren) {
              for (let j = 0; j < mgChildren.length; j += 1) {
                if (mgChildren[j].copyText) suffix += mgChildren[j].copyText;
              }
            }
          }
          if (suffix) {
            primaryTextNode.copySuffix = (primaryTextNode.copySuffix ?? "") + suffix;
          }
        }
      }
      return group(out, 0, 0, "token");
    }
    function annotationBoxes(segments, borderColumns) {
      const boxRuns = [];
      let current = null;
      for (const s of segments ?? []) {
        for (const p of s.placements ?? []) {
          const ann = getTokenAnnotations(p.token).find((a) => a.type?.endsWith("-box"));
          if (!ann) {
            if (current) {
              boxRuns.push(current);
              current = null;
            }
            continue;
          }
          const full = p.kind === "full";
          const major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
          const colKey = `${major}:${p.kind}:${full ? 0 : p.column % 2}`;
          const b = getPlacementBoxMetrics2(borderColumns, major, p.row);
          const left2 = (full ? majorColumnToLeftIndex2(major) : rightColumnToLeftIndex2(s.startMajorColumn + p.column)) * G.cellWidth;
          const width = G.cellWidth * (full ? 2 : 1);
          const boxWidthRatio = p.token?.textStyle?.[p.kind]?.annotation?.boxwidth ?? (full ? T.fullAnnotationBoxWidthRatio : T.halfAnnotationBoxWidthRatio);
          if (current && current.spanId === ann.spanId && current.colKey === colKey && current.boxWidthRatio === boxWidthRatio) {
            current.endY = b.top + b.height;
          } else {
            if (current) boxRuns.push(current);
            const boxW = width * boxWidthRatio;
            current = {
              spanId: ann.spanId,
              colKey,
              boxWidthRatio,
              type: ann.type,
              color: ann.color || (F.ruleColor ?? THEME_CONFIG.frame),
              x: left2 + (width - boxW) / 2,
              y: b.top,
              width: boxW,
              endY: b.top + b.height
            };
          }
        }
      }
      if (current) boxRuns.push(current);
      return boxRuns.map((box) => {
        const h = Math.max(1, box.endY - box.y);
        const w = box.width;
        const isFilled = box.type.startsWith("filled-");
        const ins = isFilled ? 0 : 0.5;
        const fillAttr = isFilled ? box.color : "none";
        const strokeAttr = isFilled ? "none" : box.color;
        const sw = isFilled ? 0 : 1;
        let markup;
        if (box.type.includes("chamfered")) {
          const c = Math.min(w, h) * 0.18;
          const pts = [[ins + c, ins], [w - ins - c, ins], [w - ins, ins + c], [w - ins, h - ins - c], [w - ins - c, h - ins], [ins + c, h - ins], [ins, h - ins - c], [ins, ins + c]].map(([px, py]) => `${px},${py}`).join(" ");
          markup = `<polygon points="${pts}" fill="${fillAttr}" stroke="${strokeAttr}" stroke-width="${sw}" stroke-linejoin="miter"/>`;
        } else if (box.type.includes("circle-box")) {
          markup = `<ellipse cx="${(w / 2).toFixed(2)}" cy="${(h / 2).toFixed(2)}" rx="${Math.max(0.5, w / 2 - ins).toFixed(2)}" ry="${Math.max(0.5, h / 2 - ins).toFixed(2)}" fill="${fillAttr}" stroke="${strokeAttr}" stroke-width="${sw}"/>`;
        } else {
          const r = box.type.includes("rounded") ? Math.min(w, h) * 0.18 : 0;
          markup = `<rect x="${ins}" y="${ins}" width="${Math.max(0.5, w - ins * 2)}" height="${Math.max(0.5, h - ins * 2)}" rx="${r}" ry="${r}" fill="${fillAttr}" stroke="${strokeAttr}" stroke-width="${sw}"/>`;
        }
        return { type: "svg", x: box.x, y: box.y, width: w, height: h, viewBox: [0, 0, w, h], markup };
      });
    }
    function buildWavyMarkup(midX, height, count, amp, color, lw) {
      const period = height / count;
      const cx = Math.PI * amp / 6;
      const cy = period / 12;
      const q = period / 4;
      const d = [`M ${midX.toFixed(2)} 0`];
      for (let i = 0; i < count; i++) {
        const y0 = i * period;
        d.push(
          `C ${(midX + cx).toFixed(2)} ${(y0 + cy).toFixed(2)}, ${(midX + amp).toFixed(2)} ${(y0 + q - cy).toFixed(2)}, ${(midX + amp).toFixed(2)} ${(y0 + q).toFixed(2)}`,
          `C ${(midX + amp).toFixed(2)} ${(y0 + q + cy).toFixed(2)}, ${(midX + cx).toFixed(2)} ${(y0 + 2 * q - cy).toFixed(2)}, ${midX.toFixed(2)} ${(y0 + 2 * q).toFixed(2)}`,
          `C ${(midX - cx).toFixed(2)} ${(y0 + 2 * q + cy).toFixed(2)}, ${(midX - amp).toFixed(2)} ${(y0 + 3 * q - cy).toFixed(2)}, ${(midX - amp).toFixed(2)} ${(y0 + 3 * q).toFixed(2)}`,
          `C ${(midX - amp).toFixed(2)} ${(y0 + 3 * q + cy).toFixed(2)}, ${(midX - cx).toFixed(2)} ${(y0 + 4 * q - cy).toFixed(2)}, ${midX.toFixed(2)} ${(y0 + 4 * q).toFixed(2)}`
        );
      }
      return `<path d="${d.join(" ")}" fill="none" stroke="${color}" stroke-width="${lw}" stroke-linecap="round"/>`;
    }
    function annotationLines(segments, borderColumns) {
      const runs = [];
      const active = /* @__PURE__ */ new Map();
      const resumed = /* @__PURE__ */ new Map();
      const flushInactive = (seenKeys) => {
        for (const [k, run] of active) {
          if (!seenKeys.has(k)) {
            runs.push(run);
            active.delete(k);
            resumed.delete(k);
          }
        }
      };
      for (const s of segments ?? []) {
        for (const p of s.placements ?? []) {
          const lineAnns = getTokenAnnotations(p.token).filter((a) => isContinuousLineAnnotation(a.type));
          const seenKeys = /* @__PURE__ */ new Set();
          if (lineAnns.length) {
            const full = p.kind === "full";
            const major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
            const colKey = `${major}:${p.kind}:${full ? 0 : p.column % 2}`;
            const b = getPlacementBoxMetrics2(borderColumns, major, p.row);
            const left2 = (full ? majorColumnToLeftIndex2(major) : rightColumnToLeftIndex2(s.startMajorColumn + p.column)) * G.cellWidth;
            const width = G.cellWidth * (full ? 2 : 1);
            const annCfg = p.token?.textStyle?.[p.kind]?.annotation;
            for (const ann of lineAnns) {
              const side = ann.side ?? defaultAnnotationSide(ann.type);
              const k = `${ann.spanId}:${side}`;
              seenKeys.add(k);
              const hasTrailing = side === "right" && Boolean(p.token?.trailingMarks?.length);
              const endOffset = hasTrailing ? 0.7 : 0.8;
              const prev = active.get(k);
              if (prev && prev.colKey === colKey) {
                prev.endY = b.top + b.height * endOffset;
                prev.charCount += 1;
              } else {
                if (prev) runs.push(prev);
                const isResume = resumed.get(k) === colKey;
                const xRatio = side === "left" ? annCfg?.leftx ?? (full ? T.fullAnnotationLeftXRatio : T.halfAnnotationLeftXRatio) : annCfg?.rightx ?? annCfg?.x ?? (full ? T.fullAnnotationXRatio : T.halfAnnotationXRatio);
                const lineWidth = annCfg?.linewidth ?? (full ? T.fullAnnotationLineWidth : T.halfAnnotationLineWidth);
                active.set(k, {
                  spanId: ann.spanId,
                  colKey,
                  type: ann.type,
                  side,
                  color: ann.color || (F.ruleColor ?? THEME_CONFIG.frame),
                  x: left2 + width * xRatio,
                  y: b.top + b.height * (isResume ? 0.1 : 0.2),
                  endY: b.top + b.height * endOffset,
                  lineWidth,
                  cellWidth: width,
                  charCount: 1
                });
              }
              if (hasTrailing) {
                runs.push(active.get(k));
                active.delete(k);
                resumed.set(k, colKey);
                seenKeys.delete(k);
              } else {
                resumed.delete(k);
              }
            }
          }
          flushInactive(seenKeys);
        }
      }
      flushInactive(/* @__PURE__ */ new Set());
      const barWidth = Math.max(2.5, G.cellWidth * 0.08);
      return runs.map((run) => {
        const h = Math.max(1, run.endY - run.y);
        if (run.type === "filled-bar" || run.type === "outlined-bar") {
          const r = barWidth * (run.type === "filled-bar" ? 0.2 : 0.1);
          const markup2 = run.type === "filled-bar" ? `<rect x="0" y="0" width="${barWidth}" height="${h}" rx="${r}" ry="${r}" fill="${run.color}"/>` : `<rect x="0.5" y="0.5" width="${Math.max(0.5, barWidth - 1)}" height="${Math.max(0.5, h - 1)}" rx="${r}" ry="${r}" fill="none" stroke="${run.color}" stroke-width="1"/>`;
          const boxX = run.x - barWidth / 2;
          return { type: "svg", x: boxX, y: run.y, width: barWidth, height: h, viewBox: [0, 0, barWidth, h], markup: markup2 };
        }
        const lw = run.lineWidth;
        if (run.type === "double-line") {
          const gap = Math.max(2, run.cellWidth * 0.055);
          const w2 = gap + lw * 2;
          const markup2 = `<line x1="${lw}" y1="0" x2="${lw}" y2="${h}" stroke="${run.color}" stroke-width="${lw}" stroke-linecap="round"/><line x1="${(lw + gap).toFixed(2)}" y1="0" x2="${(lw + gap).toFixed(2)}" y2="${h}" stroke="${run.color}" stroke-width="${lw}" stroke-linecap="round"/>`;
          return { type: "svg", x: run.x - w2 / 2, y: run.y, width: w2, height: h, viewBox: [0, 0, w2, h], markup: markup2 };
        }
        if (run.type === "wavy-line") {
          const amp = Math.max(1.2, run.cellWidth * 0.032);
          const w2 = (amp + lw) * 2;
          const count = Math.max(1, run.charCount * 3);
          const markup2 = buildWavyMarkup(w2 / 2, h, count, amp, run.color, lw);
          return { type: "svg", x: run.x - w2 / 2, y: run.y, width: w2, height: h, viewBox: [0, 0, w2, h], markup: markup2 };
        }
        const w = lw * 2;
        if (run.type === "dashed-line") {
          const dash = `${(lw * 3).toFixed(2)},${(lw * 2.5).toFixed(2)}`;
          const markup2 = `<line x1="${lw}" y1="0" x2="${lw}" y2="${h}" stroke="${run.color}" stroke-width="${lw}" stroke-dasharray="${dash}" stroke-linecap="butt"/>`;
          return { type: "svg", x: run.x - lw, y: run.y, width: w, height: h, viewBox: [0, 0, w, h], markup: markup2 };
        }
        if (run.type === "dotted-line") {
          const dash = `0.01,${(lw * 2.6).toFixed(2)}`;
          const markup2 = `<line x1="${lw}" y1="0" x2="${lw}" y2="${h}" stroke="${run.color}" stroke-width="${lw}" stroke-dasharray="${dash}" stroke-linecap="round"/>`;
          return { type: "svg", x: run.x - lw, y: run.y, width: w, height: h, viewBox: [0, 0, w, h], markup: markup2 };
        }
        const markup = `<line x1="${lw}" y1="0" x2="${lw}" y2="${h}" stroke="${run.color}" stroke-width="${lw}" stroke-linecap="round"/>`;
        return { type: "svg", x: run.x - lw, y: run.y, width: w, height: h, viewBox: [0, 0, w, h], markup };
      });
    }
    return {
      getBaseTokenFontSize: getBaseTokenFontSize2,
      getTokenTextFont: getTokenTextFont2,
      getPlacementBoxMetrics: getPlacementBoxMetrics2,
      majorColumnToLeftIndex: majorColumnToLeftIndex2,
      rightColumnToLeftIndex: rightColumnToLeftIndex2,
      group,
      rect,
      line,
      fontFor,
      text,
      border,
      marks,
      token,
      annotationBoxes,
      annotationLines
    };
  }

  // engine/scene/title.js
  function createTitleRenderer(context, segmentCharCounts, primitives) {
    const { grid: G, frame: F } = context;
    const {
      getBaseTokenFontSize: getBaseTokenFontSize2,
      group,
      rect,
      line,
      fontFor,
      text,
      token,
      annotationBoxes,
      annotationLines
    } = primitives;
    function title(model, options, labels) {
      const t2 = model.titleLayout, top = t2.top ?? 0, inner = F.dividerStrokeWidth / 2;
      const [insetX, insetY] = getBorderStyleInsets(
        F.borderGap,
        F.borderStyle,
        F.outerStrokeWidth,
        F.dividerStrokeWidth
      );
      const out = [
        rect(
          inner,
          top + inner,
          t2.width - F.dividerStrokeWidth,
          t2.height - F.dividerStrokeWidth,
          "none",
          F.ruleColor ?? THEME_CONFIG.frame,
          F.dividerStrokeWidth
        ),
        rect(
          insetX,
          top + insetY,
          t2.width - insetX * 2,
          t2.height - insetY * 2,
          "none",
          F.ruleColor ?? THEME_CONFIG.frame,
          F.outerStrokeWidth
        )
      ];
      for (const c of t2.columns)
        if (c.showDividerAfter && (t2.dividersOverride || F.showDividers))
          out.push(
            line(c.x, top, c.x, top + t2.height, F.ruleColor ?? THEME_CONFIG.frame, F.dividerStrokeWidth)
          );
      const box = t2.topBox;
      if (box)
        out.push(
          group(
            box.characters.map(
              (ch, i) => text(
                ch,
                (box.width + box.textWidth - box.fontSize) / 2 - i * box.advance,
                box.top + box.height / 2,
                box.fontSize,
                fontFor("full", box.font),
                {
                  baselineMode: "svg-middle",
                  pdfWritingMode: "horizontal",
                  source: {
                    line: box.origin?.line ?? box.lineNumber ?? null,
                    ...box.origin?.file ? { file: box.origin.file } : {},
                    charIndex: i
                  }
                }
              )
            ),
            0,
            0,
            "title-topbox-content"
          )
        );
      for (const c of t2.columns)
        out.push(
          group(
            c.tokenModels.map((m, i) => token({
              ...m,
              source: m.source ? { ...m.source, charIndex: i } : { token: m.placement?.label ?? null, charIndex: i }
            }, options, labels, true)),
            0,
            0,
            "title-column"
          )
        );
      const lineItems = annotationLines(model.segments ?? [], model.borderColumns);
      if (lineItems.length) out.push(...lineItems);
      const boxItems = annotationBoxes(model.segments ?? [], model.borderColumns, options);
      if (boxItems.length) out.unshift(...boxItems);
      return out;
    }
    return title;
  }

  // engine/scene/build.js
  function createSceneRenderer(context, segmentCharCounts = /* @__PURE__ */ new Map(), boundsOptions = null) {
    const { grid: G, leaf: L, frame: F, token: T } = context;
    const primitives = createScenePrimitives(context, segmentCharCounts);
    const {
      getBaseTokenFontSize: getBaseTokenFontSize2,
      getTokenTextFont: getTokenTextFont2,
      getPlacementBoxMetrics: getPlacementBoxMetrics2,
      majorColumnToLeftIndex: majorColumnToLeftIndex2,
      rightColumnToLeftIndex: rightColumnToLeftIndex2,
      group,
      rect,
      line,
      fontFor,
      text,
      border,
      marks,
      token,
      annotationBoxes,
      annotationLines
    } = primitives;
    const title = createTitleRenderer(context, segmentCharCounts, primitives);
    function page(model, width, height, options, labels, includeBorder) {
      if (model.titleLayout) return title(model, options, labels);
      const out = [];
      if (!options.borderMode) {
        for (let x = 0; x <= width; x += G.cellWidth * 2)
          out.push(line(x, 0, x, height, THEME_CONFIG.guideStrong, 1));
        if (options.showHorizontal)
          for (let y = 0; y <= height; y += G.cellHeight)
            out.push(line(0, y, width, y, THEME_CONFIG.guide, 1));
      }
      if (includeBorder)
        out.push(
          ...options.borderMode ? border(model.borderColumns) : [
            rect(
              F.simpleStrokeWidth / 2,
              F.simpleStrokeWidth / 2,
              width - F.simpleStrokeWidth,
              height - F.simpleStrokeWidth,
              "none",
              F.ruleColor ?? THEME_CONFIG.simpleBorderStroke,
              F.simpleStrokeWidth
            )
          ]
        );
      for (const s of model.segments ?? []) {
        if (s.attributions) {
          const fullFontSize = primitives.getBaseTokenFontSize("full", "normal");
          const fullFont = fontFor("full", null, "normal");
          const halfFontSize = primitives.getBaseTokenFontSize("half", "normal");
          const halfFont = fontFor("half", null, "normal");
          const items = s.attributions.map((item, i) => {
            const isHalf = item.kind === "half";
            return text(item.character, item.x, item.y, isHalf ? halfFontSize : fullFontSize, isHalf ? halfFont : fullFont, {
              baselineMode: "svg-middle",
              source: {
                line: item.origin?.line ?? item.lineNumber,
                ...item.origin?.file ? { file: item.origin.file } : {},
                charIndex: i
              }
            });
          });
          out.push(group(items, 0, 0, "attributions"));
          continue;
        }
        if (s.image) {
          const image = s.image;
          out.push({
            type: "svg",
            name: "column-image",
            x: image.left,
            y: image.top,
            width: image.width,
            height: image.height,
            viewBox: image.viewBox,
            markup: image.markup,
            source: {
              line: s.segment.origin?.line ?? s.segment.lineNumber,
              ...s.segment.origin ? { file: s.segment.origin.file } : {}
            }
          });
          continue;
        }
        const segLine = s.segment?.origin?.line ?? s.segment?.lineNumber ?? null;
        const segFile = s.segment?.origin ? s.segment.origin.file : void 0;
        const segParagraph = s.segment?.paragraphId || void 0;
        const segKey = segParagraph ?? `${segFile ?? ""}:${segLine ?? ""}`;
        for (const p of s.placements) {
          const full = p.kind === "full", major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
          const b = getPlacementBoxMetrics2(model.borderColumns, major, p.row);
          const charIndex = segmentCharCounts.get(segKey) ?? 0;
          segmentCharCounts.set(segKey, charIndex + 1);
          const source = { line: segLine, token: p.label, charIndex };
          if (segFile !== void 0) source.file = segFile;
          if (segParagraph !== void 0) source.paragraph = segParagraph;
          if (s.segment?.headingLevel) source.headingLevel = s.segment.headingLevel;
          const m = {
            kind: p.kind,
            label: getResolvedLabel(p, labels),
            trailingMarks: p.token?.trailingMarks,
            sizeVariant: p.token?.sizeVariant ?? "normal",
            annotations: p.token?.annotations ?? (p.token?.annotation ? [p.token.annotation] : []),
            annotation: p.token?.annotation ?? null,
            textStyle: p.token?.textStyle,
            left: (full ? majorColumnToLeftIndex2(major) : rightColumnToLeftIndex2(s.startMajorColumn + p.column)) * G.cellWidth,
            top: b.top,
            width: G.cellWidth * (full ? 2 : 1),
            height: b.height,
            side: full ? null : p.column % 2 === 0 ? "right" : "left",
            placement: p,
            source
          };
          out.push(token(m, options, labels));
        }
      }
      const svgBox = (x, y, w, h, markup) => ({ type: "svg", x, y, width: w, height: h, viewBox: [0, 0, w, h], markup });
      const lineItems = annotationLines(model.segments ?? [], model.borderColumns);
      if (lineItems.length) out.push(...lineItems);
      const boxItems = annotationBoxes(model.segments ?? [], model.borderColumns, options);
      if (boxItems.length) out.unshift(...boxItems);
      const renderNoteItems = (items, groupName, debugStroke) => {
        if (!items?.length) return;
        const nodes = [];
        for (const item of items) {
          if (options.debug) {
            nodes.push(
              rect(
                item.box.left,
                item.box.top,
                item.box.right - item.box.left,
                item.box.bottom - item.box.top,
                "none",
                debugStroke,
                0.5
              )
            );
          }
          const itemFont = fontFor("full", item.font, "normal");
          for (const g of item.glyphs) {
            if (options.debug) {
              nodes.push(
                rect(
                  g.x - item.colWidth / 2,
                  g.y - item.cellHeight / 2,
                  item.colWidth,
                  item.cellHeight,
                  "none",
                  THEME_CONFIG.frame,
                  0.35
                )
              );
            }
            nodes.push(
              text(g.character, g.x, g.y, item.fontSize, itemFont, {
                fill: item.color,
                baselineMode: "linebox",
                source: {
                  line: item.origin?.line ?? item.lineNumber,
                  ...item.origin?.file ? { file: item.origin.file } : {},
                  noteKind: groupName,
                  ...Number.isInteger(item.noteIndex) ? { noteIndex: item.noteIndex } : {},
                  ...item.side ? { side: item.side } : {},
                  ...Number.isInteger(g.charIndex) ? { charIndex: g.charIndex } : {}
                }
              })
            );
            if (g.trailingMarks?.length) {
              const markGroups = marks(
                g.trailingMarks,
                "full",
                {
                  left: g.x - item.colWidth / 2,
                  top: g.y - item.cellHeight / 2,
                  width: item.colWidth,
                  height: item.cellHeight,
                  textStyle: {
                    full: {
                      normal: { size: item.fontSize, font: item.font },
                      punctuation: { display: true }
                    }
                  }
                },
                "normal"
              );
              for (const mg of markGroups) {
                for (const child of mg.children ?? []) {
                  if (child.type === "text") child.fill = item.color;
                  else if (child.type === "svg" && child.markup) {
                    child.markup = child.markup.replaceAll(THEME_CONFIG.frame, item.color);
                  }
                }
              }
              nodes.push(...markGroups);
            }
            for (const ann of g.annotations ?? []) {
              const asset = getAnnotationAsset(ann.type);
              if (!asset) continue;
              const markScale = item.fontSize / (asset.unitsPerEm || 1024);
              const markW = asset.viewBoxWidth * markScale;
              const markH = asset.viewBoxHeight * markScale;
              nodes.push({
                type: "svg",
                x: g.x + item.colWidth * 0.42 - markW / 2,
                y: g.y - markH / 2,
                width: markW,
                height: markH,
                viewBox: [0, 0, asset.viewBoxWidth, asset.viewBoxHeight],
                markup: asset.innerMarkup.replaceAll("currentColor", ann.color || item.color)
              });
            }
          }
        }
        out.push(group(nodes, 0, 0, groupName));
      };
      renderNoteItems(model.sidetextItems, "sidetext", "#059669");
      renderNoteItems(model.sidenoteItems, "sidenote", "#7c3aed");
      if (model.meipiItems?.length) {
        const meipiNodes = [];
        if (options.debug) {
          meipiNodes.push(line(0, -L.leafMarginTop, width, -L.leafMarginTop, "#dc2626", 0.5));
        }
        for (const item of model.meipiItems) {
          if (options.debug) {
            meipiNodes.push(
              rect(
                item.box.left,
                item.box.top,
                item.box.right - item.box.left,
                item.box.bottom - item.box.top,
                "none",
                "#2563eb",
                0.5
              )
            );
          }
          if (item.leaderPoints?.length >= 2) {
            for (let i = 0; i < item.leaderPoints.length - 1; i++) {
              const [x1, y1] = item.leaderPoints[i];
              const [x2, y2] = item.leaderPoints[i + 1];
              meipiNodes.push(line(x1, y1, x2, y2, item.color, item.linewidth));
            }
          }
          const meipiFont = fontFor("full", item.font, "normal");
          for (const g of item.glyphs) {
            if (options.debug) {
              meipiNodes.push(
                rect(
                  g.x - item.colWidth / 2,
                  g.y - item.cellHeight / 2,
                  item.colWidth,
                  item.cellHeight,
                  "none",
                  THEME_CONFIG.frame,
                  0.35
                )
              );
            }
            meipiNodes.push(
              text(g.character, g.x, g.y, item.fontSize, meipiFont, {
                fill: item.color,
                baselineMode: "svg-middle",
                source: {
                  line: item.origin?.line ?? item.lineNumber,
                  ...item.origin?.file ? { file: item.origin.file } : {},
                  noteKind: "meipi",
                  ...Number.isInteger(item.noteIndex) ? { noteIndex: item.noteIndex } : {},
                  ...Number.isInteger(g.charIndex) ? { charIndex: g.charIndex } : {}
                }
              })
            );
            if (g.trailingMarks?.length) {
              meipiNodes.push(
                ...marks(
                  g.trailingMarks,
                  "full",
                  {
                    left: g.x - item.colWidth / 2,
                    top: g.y - item.cellHeight / 2,
                    width: item.colWidth,
                    height: item.cellHeight,
                    textStyle: {
                      full: {
                        normal: { size: item.fontSize, font: item.font },
                        punctuation: { display: true }
                      }
                    }
                  },
                  "normal"
                )
              );
            }
            for (const ann of g.annotations ?? []) {
              const asset = getAnnotationAsset(ann.type);
              if (!asset) continue;
              const markScale = item.fontSize / (asset.unitsPerEm || 1024);
              const markW = asset.viewBoxWidth * markScale;
              const markH = asset.viewBoxHeight * markScale;
              meipiNodes.push({
                type: "svg",
                x: g.x + item.colWidth * 0.42 - markW / 2,
                y: g.y - markH / 2,
                width: markW,
                height: markH,
                viewBox: [0, 0, asset.viewBoxWidth, asset.viewBoxHeight],
                markup: asset.innerMarkup.replaceAll("currentColor", ann.color || item.color)
              });
            }
          }
          if (item.headLabel) {
            meipiNodes.push(
              text(item.headLabel, item.headX, item.headY - item.fontSize * 0.6, item.fontSize * 0.68, meipiFont, {
                fill: item.color,
                baselineMode: "svg-middle",
                source: {
                  line: item.origin?.line ?? item.lineNumber,
                  ...item.origin?.file ? { file: item.origin.file } : {},
                  noteKind: "meipi",
                  ...Number.isInteger(item.noteIndex) ? { noteIndex: item.noteIndex } : {},
                  charIndex: 0
                }
              })
            );
          } else if (item.headMark) {
            const asset = getAnnotationAsset(item.headMark);
            if (asset) {
              const markScale = item.fontSize / (asset.unitsPerEm || 1024);
              const markW = asset.viewBoxWidth * markScale;
              const markH = asset.viewBoxHeight * markScale;
              meipiNodes.push({
                type: "svg",
                x: item.headX - markW / 2,
                y: item.headY - item.fontSize * 0.55 - markH / 2,
                width: markW,
                height: markH,
                viewBox: [0, 0, asset.viewBoxWidth, asset.viewBoxHeight],
                markup: asset.innerMarkup.replaceAll("currentColor", item.color)
              });
            }
          }
        }
        out.push(group(meipiNodes, 0, 0, "meipi"));
      }
      return out;
    }
    function banxin(box) {
      const b = getBanxinLayout(box, context, boundsOptions), out = [];
      for (const p of b.parts) {
        if (p.xiangbiRect) {
          out.push(
            rect(
              p.xiangbiRect.left,
              p.xiangbiRect.top,
              p.xiangbiRect.width,
              p.xiangbiRect.height,
              F.ruleColor ?? THEME_CONFIG.frame
            )
          );
        }
        for (const tail of Object.values(p.fishTails))
          if (tail)
            out.push({
              type: "svg",
              x: 0,
              y: 0,
              width: b.width,
              height: b.height,
              viewBox: [0, 0, b.width, b.height],
              markup: createFishTailSvgMarkup(tail, tail.flipped, tail.type, context)
            });
      }
      for (const e of getBanxinTextEntries(b, true, context, boundsOptions))
        out.push(
          text(
            e.char,
            e.x,
            e.spacing === "metrics" ? e.top : e.y,
            e.fontSize,
            fontFor(e.className === "banxin-text-half" ? "half" : "full", e.font),
            {
              fill: F.ruleColor ?? THEME_CONFIG.frame,
              scaleX: e.scaleX,
              ...e.spacing === "metrics" ? { direction: "ttb", features: { vpal: 1, vkrn: 1 } } : {},
              baselineMode: e.spacing === "bounds" && e.boundsMidRatio != null ? "bounds-center" : "svg-middle",
              ...e.spacing === "bounds" && e.boundsMidRatio != null ? { boundsMidRatio: e.boundsMidRatio } : {},
              pdfSelectable: false
            }
          )
        );
      return group(out, b.left, b.top, "banxin");
    }
    function renderItem(item, index, options, labels) {
      const width = item.width + 2 * L.leafMarginSide, height = item.height + L.leafMarginTop + L.leafMarginBottom, content = [];
      if (item.type === "page")
        content.push(
          ...page(item.pageModel, item.width, item.height, options, labels, true)
        );
      else if (item.type === "title-folio")
        content.push(
          group(
            page(
              item.rightPage,
              item.rightPage.width ?? item.rightPageWidth,
              item.height,
              options,
              labels,
              true
            ),
            item.leftPageWidth + item.gapWidth
          )
        );
      else {
        content.push(
          group(
            page(
              item.rightPage,
              item.rightPage.width,
              item.rightPage.height,
              options,
              labels,
              !options.borderMode
            ),
            item.leftPage.width + item.gapWidth
          ),
          group(
            page(
              item.leftPage,
              item.leftPage.width,
              item.leftPage.height,
              options,
              labels,
              !options.borderMode
            )
          ),
          banxin(item.banxin)
        );
        if (options.borderMode) content.push(...border(item.borderColumns));
      }
      return {
        name: `${item.type}-${index + 1}`,
        pageKind: item.type,
        width,
        height,
        children: [
          rect(0, 0, width, height, L.itemBackground),
          rect(
            0.5,
            0.5,
            width - 1,
            height - 1,
            "none",
            "rgba(124,24,35,0.06)",
            1
          ),
          group(content, L.leafMarginSide, L.leafMarginTop)
        ]
      };
    }
    return renderItem;
  }
  function advancePageSegmentCharCounts(model, segmentCharCounts) {
    if (!model || model.titleLayout) return;
    for (const s of model.segments ?? []) {
      if (s.attributions || s.image) continue;
      const segLine = s.segment?.origin?.line ?? s.segment?.lineNumber ?? null;
      const segFile = s.segment?.origin ? s.segment.origin.file : void 0;
      const segParagraph = s.segment?.paragraphId || void 0;
      const segKey = segParagraph ?? `${segFile ?? ""}:${segLine ?? ""}`;
      const count = s.placements?.length ?? 0;
      if (count > 0) {
        segmentCharCounts.set(segKey, (segmentCharCounts.get(segKey) ?? 0) + count);
      }
    }
  }
  function advanceItemSegmentCharCounts(item, segmentCharCounts) {
    if (item.type === "page") {
      advancePageSegmentCharCounts(item.pageModel, segmentCharCounts);
    } else if (item.type === "title-folio") {
      advancePageSegmentCharCounts(item.rightPage, segmentCharCounts);
    } else {
      advancePageSegmentCharCounts(item.rightPage, segmentCharCounts);
      advancePageSegmentCharCounts(item.leftPage, segmentCharCounts);
    }
  }
  function buildScene(layout, options, labels = /* @__PURE__ */ new Map(), revision = 0) {
    console.time("[scene] a-render-items");
    console.log(`[scene] items: ${layout.items.length}, types: ${layout.items.map((i) => i.type).join(",")}`);
    const segmentCharCounts = /* @__PURE__ */ new Map();
    const boundsOptions = {
      fontBounds: layout.fontBounds ?? null,
      fontDefinitions: layout.fontDefinitions ?? null
    };
    const onlyPageIndices = options?.onlyPageIndices ?? null;
    const skipReadingOrder = Boolean(options?.skipReadingOrder);
    const pages = [];
    for (let index = 0; index < layout.items.length; index += 1) {
      const item = layout.items[index];
      if (onlyPageIndices && !onlyPageIndices.has(index)) {
        advanceItemSegmentCharCounts(item, segmentCharCounts);
        continue;
      }
      const built = createSceneRenderer(
        item.context ?? layout.context ?? createLayoutContext(),
        segmentCharCounts,
        boundsOptions
      )(item, index, options, labels);
      if (onlyPageIndices) {
        built._sourcePageIndex = index;
      }
      pages.push(built);
    }
    console.timeEnd("[scene] a-render-items");
    let textByIdSize = 0;
    if (!skipReadingOrder) {
      let identify = function(nodes, prefix) {
        nodes.forEach((n, i) => {
          n.id = `${prefix}/${i}`;
          if (n.children) identify(n.children, n.id);
        });
      };
      console.time("[scene] b-identify");
      pages.forEach((p, i) => {
        identify(p.children, `page-${i}`);
        p.readingOrder = createReadingOrder(p.children);
      });
      console.timeEnd("[scene] b-identify");
      console.time("[scene] c-collect-text");
      const textById = /* @__PURE__ */ new Map();
      const collectText = (nodes) => nodes.forEach((node) => {
        if (node.type === "text") textById.set(node.id, node);
        collectText(node.children ?? []);
      });
      pages.forEach((page) => collectText(page.children));
      textByIdSize = textById.size;
      console.timeEnd("[scene] c-collect-text");
      console.time("[scene] d-paragraph-ends");
      const bodyFlows = pages.flatMap(
        (page) => page.readingOrder.filter((flow) => flow.kind === "body")
      );
      const sourceLine = (flow) => flow?.nodes.map((id) => sourceParagraph(textById.get(id)?.source)).find((line) => line != null);
      bodyFlows.forEach((flow, i) => {
        const line = sourceLine(flow);
        if (line != null && line === sourceLine(bodyFlows[i + 1])) return;
        const last = textById.get(flow.nodes.at(-1));
        if (last) last.pdfParagraphEnd = true;
      });
      console.timeEnd("[scene] d-paragraph-ends");
    }
    console.time("[scene] e-resolve-fonts");
    const rawFontDefinitions = layout.documentModel?.fontSetup ?? {};
    const sharedSubstitutions = layout.documentModel?.substitutions ?? null;
    const fontDefinitions = {};
    for (const [name, def] of Object.entries(rawFontDefinitions)) {
      fontDefinitions[name] = sharedSubstitutions ? { ...def, substitutions: { ...sharedSubstitutions } } : { ...def };
    }
    const used = /* @__PURE__ */ new Set();
    const resolveFonts = (nodes) => nodes.forEach((n) => {
      if (n.type === "text") {
        used.add(n.font);
        if (fontDefinitions[n.font]?.opticalCorrection !== true) n.opticalCorrection = false;
      }
      resolveFonts(n.children ?? []);
    });
    pages.forEach((p) => resolveFonts(p.children));
    if (sharedSubstitutions) {
      for (const fontName of used) {
        if (!Object.hasOwn(fontDefinitions, fontName)) {
          fontDefinitions[fontName] = { opticalCorrection: false, substitutions: { ...sharedSubstitutions } };
        }
      }
    }
    console.timeEnd("[scene] e-resolve-fonts");
    let totalNodes = 0;
    const countNodes = (nodes) => nodes.forEach((n) => {
      totalNodes++;
      if (n.children) countNodes(n.children);
    });
    pages.forEach((p) => countNodes(p.children));
    console.log(`[scene] pages: ${pages.length}, total nodes: ${totalNodes}, textById: ${textByIdSize}`);
    const outline = [];
    const docMeta = layout.documentModel?.metadata ?? {};
    const metadata = {};
    if (docMeta["work-title"] || docMeta.title) metadata.title = String(docMeta["work-title"] || docMeta.title);
    if (docMeta.author) metadata.author = String(docMeta.author);
    if (docMeta.edition) metadata.subject = String(docMeta.edition);
    if (!skipReadingOrder && !onlyPageIndices) {
      const seenOutlineSegments = /* @__PURE__ */ new Set();
      const collectSegments = (segments, pageIndex) => {
        for (const s of segments ?? []) {
          const seg = s.segment;
          if (seg?.outlineAnchor && seg.headingLevel && seg.headingTitle && !seenOutlineSegments.has(seg)) {
            seenOutlineSegments.add(seg);
            outline.push({
              level: seg.headingLevel,
              title: String(seg.headingTitle),
              pageIndex
            });
          }
        }
      };
      for (let index = 0; index < layout.items.length; index += 1) {
        const item = layout.items[index];
        if (item.type === "page") {
          collectSegments(item.pageModel?.segments, index);
        } else if (item.type === "folio") {
          collectSegments(item.rightPage?.segments, index);
          collectSegments(item.leftPage?.segments, index);
        }
      }
    }
    return {
      version: 1,
      revision,
      mode: layout.mode,
      fonts: [...used],
      fontDefinitions,
      ...sharedSubstitutions ? { substitutions: { ...sharedSubstitutions } } : {},
      ...outline.length ? { outline } : {},
      ...Object.keys(metadata).length ? { metadata } : {},
      pages
    };
  }
  function createReadingOrder(nodes) {
    const entries = [], titles = [], auxiliary = [];
    const texts = (items) => items.flatMap(
      (n) => n.type === "text" ? n.pdfSelectable === false ? [] : [n] : texts(n.children ?? [])
    );
    const visit = (items) => items.forEach((n) => {
      if (n.name === "banxin") {
        auxiliary.push({
          kind: "auxiliary",
          nodes: texts([n]).map((t2) => t2.id)
        });
        return;
      }
      if (n.name === "title-topbox-content" || n.name === "title-column") {
        titles.push({ kind: "title", nodes: texts([n]).map((t2) => t2.id) });
        return;
      }
      if (n.name === "token" || n.type === "text") {
        const content = texts([n]), primary = content[0];
        if (primary)
          entries.push({
            order: primary.source?.token ?? Number.MAX_SAFE_INTEGER,
            paragraph: sourceParagraph(primary.source) ?? n.id,
            headingLevel: primary.source?.headingLevel ?? 0,
            nodes: content.map((t2) => t2.id)
          });
        return;
      }
      visit(n.children ?? []);
    });
    visit(nodes);
    entries.sort((a, b) => a.order - b.order);
    const flows = [...titles];
    let paragraph = null;
    for (const entry of entries) {
      if (paragraph !== entry.paragraph) {
        const flow = { kind: "body", nodes: [] };
        if (entry.headingLevel) flow.headingLevel = entry.headingLevel;
        flows.push(flow);
        paragraph = entry.paragraph;
      }
      flows.at(-1).nodes.push(...entry.nodes);
    }
    return [...flows, ...auxiliary].filter((flow) => flow.nodes.length);
  }

  // engine/scene/missing_glyphs.js
  function missingCharacters(node) {
    const bytes = new Set(node.missingClusters ?? []), result = [];
    let byte = 0;
    for (const character of node.text) {
      result.push({ character, missing: bytes.has(byte) });
      byte += new TextEncoder().encode(character).length;
    }
    return result;
  }
  var escapeText = (s) => String(s).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll('"', "&quot;");
  function previewCharacters(node) {
    const rules = new Map((node.substitutions ?? []).map((rule) => [rule.cluster, rule]));
    let byte = 0;
    return missingCharacters(node).map((item) => {
      const rule = rules.get(byte);
      byte += new TextEncoder().encode(item.character).length;
      return { ...item, displayCharacter: !item.missing && rule?.from === item.character.codePointAt(0) ? String.fromCodePoint(rule.to) : item.character };
    });
  }
  function markedText(node) {
    if (!node.missingClusters?.length && !node.substitutions?.length) return escapeText(node.text);
    return previewCharacters(node).map(({ character, displayCharacter, missing }) => missing ? `<span class="scene-missing-glyph" data-missing-original="${escapeText(character)}" title="Missing glyph: U+${character.codePointAt(0).toString(16).toUpperCase()}">\u3007</span>` : displayCharacter !== character ? `<span data-source-original="${escapeText(character)}" title="${escapeText(character)} \u2192 ${escapeText(displayCharacter)}">${escapeText(displayCharacter)}</span>` : escapeText(character)).join("");
  }

  // engine/scene/html_columns.js
  var esc = (s) => String(s).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll('"', "&quot;");
  var styleKey = (n) => JSON.stringify([
    n.font,
    n.size,
    n.scaleX ?? 1,
    n.correction ?? 0,
    n.fill,
    n.shadow,
    Object.entries(n.features ?? {}).sort(),
    n.pdfSelectable !== false
  ]);
  function columnTextMarkup(nodes, page, order = /* @__PURE__ */ new Map()) {
    const sorted = [...nodes].sort((a, b) => (order.get(a.id) ?? 0) - (order.get(b.id) ?? 0));
    const runs = [];
    for (const n of sorted) {
      const last = runs.at(-1), previous = last?.nodes.at(-1);
      const step = previous && n.y - previous.y;
      if (!last || Math.abs(last.nodes[0].x - n.x) > 0.01 || step <= 0 || last.style !== styleKey(n) || last.step != null && Math.abs(step - last.step) > 0.01)
        runs.push({ nodes: [n], style: styleKey(n), step: null });
      else {
        last.step ??= step;
        last.nodes.push(n);
      }
    }
    const html = runs.map(({ nodes: run, step }) => {
      const first = run[0], size = first.size, advance = step ?? size;
      const family = first.browserFamily ?? (first.font === "fangsong" ? "HalfRow Fangsong" : "HalfRow Ouyang");
      const features = Object.entries(first.features ?? {}).map(([k, v]) => `'${k}' ${Number(v)}`).join(",") || "normal";
      const style = `left:${first.x - size / 2}px;top:${first.y - size / 2}px;width:${size}px;height:${run.length * advance + Math.max(0, size - advance)}px;font-family:'${family}';font-size:${size}px;line-height:${size}px;letter-spacing:${advance - size}px;color:${first.fill ?? "#111"};font-feature-settings:${features};transform:translateX(${first.correction ?? 0}px) scaleX(${first.scaleX ?? 1})` + (first.shadow ? `;text-shadow:0 ${first.shadow.dy}px 0 ${first.shadow.fill}` : "");
      const mapping = run.map((n) => [n.id, n.text.length]);
      return `<div class="scene-text-column" data-scene-run="${esc(JSON.stringify(mapping))}" data-selectable="${first.pdfSelectable !== false}" style="${esc(style)}">${run.map(markedText).join("")}</div>`;
    }).join("");
    return `<foreignObject x="0" y="0" width="${page.width}" height="${page.height}" class="scene-html-text"><div xmlns="http://www.w3.org/1999/xhtml" class="scene-column-layer">${html}</div></foreignObject>`;
  }

  // engine/scene/svg.js
  var esc2 = (value) => String(value).replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll('"', "&quot;");
  var attr = (key, value) => value === void 0 ? "" : ` ${key}="${esc2(value)}"`;
  function scenePageSvg(page, outlines, prefix = "scene", sharedKeys = null, { browserText = false } = {}) {
    const keys = sharedKeys ?? /* @__PURE__ */ new Map();
    let count = keys.size;
    function glyphs(n, shadow = false) {
      return n.glyphs.map((g) => {
        const key = g.key ?? `${n.fontIdentity}:${g.gid}`;
        const outline = outlines.get(key);
        if (!outline) throw new Error(`Missing outline: ${key}`);
        if (!keys.has(key)) keys.set(key, `${prefix}-glyph-${count++}`);
        return `<use href="#${keys.get(key)}" transform="translate(${g.x} ${g.y + (shadow ? n.shadow.dy : 0)}) scale(${n.size / outline.upem * n.scaleX} ${n.size / outline.upem})"/>`;
      }).join("");
    }
    const order = new Map((page.readingOrder ?? []).flatMap((f) => f.nodes).map((id, i) => [id, i]));
    function children(items) {
      if (!browserText) return items.map(node).join("");
      const chunks = [];
      for (let i = 0; i < items.length; ) {
        if (items[i].name !== "token") {
          chunks.push(node(items[i++]));
          continue;
        }
        const tokens = [];
        while (i < items.length && items[i].name === "token") tokens.push(items[i++]);
        const texts = tokens.flatMap((t2) => t2.children.filter((n) => n.type === "text" && n.pdfWritingMode === "vertical" && (n.placement ?? "cell") === "cell"));
        const ids = new Set(texts.map((n) => n.id));
        chunks.push(...tokens.map((t2) => node({ ...t2, children: t2.children.filter((n) => !ids.has(n.id)) })));
        if (texts.length) chunks.push(columnTextMarkup(texts, page, order));
      }
      return chunks.join("");
    }
    let clipCount = 0;
    const clips = [];
    function nativeText(n) {
      const vertical = n.pdfWritingMode === "vertical" && (n.placement ?? "cell") === "cell";
      const [x, y] = vertical ? [n.x + (n.correction ?? 0), n.y] : n.baseline;
      const family = n.browserFamily ?? (n.font === "fangsong" ? "HalfRow Fangsong" : "HalfRow Ouyang");
      const features = Object.entries(n.features ?? {}).map(([tag, value]) => `'${tag}' ${Number(value)}`).join(",");
      const style = [
        "font-weight:400",
        "font-style:normal",
        "font-synthesis:none",
        "white-space:pre",
        `font-feature-settings:${features || "normal"}`,
        `writing-mode:${vertical ? "vertical-rl" : "horizontal-tb"}`,
        ...vertical ? ["text-orientation:upright"] : [],
        ...n.shadow ? [`text-shadow:0 ${n.shadow.dy}px 0 ${n.shadow.fill}`] : []
      ].join(";");
      const marked = n.missingClusters?.length || n.substitutions?.length;
      const content = marked ? previewCharacters(n).map(({ character, displayCharacter, missing }) => missing ? `<tspan fill="#d90000" data-missing-original="${esc2(character)}">\u3007</tspan>` : displayCharacter !== character ? `<tspan data-source-original="${esc2(character)}">${esc2(displayCharacter)}</tspan>` : esc2(character)).join("") : esc2(n.text);
      return `<text data-scene-text="${esc2(n.id)}" data-selectable="${n.pdfSelectable !== false}" class="scene-preview-text" x="0" y="0" transform="translate(${x} ${y}) scale(${n.scaleX} 1)" font-family="${family}" font-size="${n.size}" fill="${esc2(n.fill ?? "#111111")}" text-anchor="${vertical ? "middle" : "start"}" dominant-baseline="${vertical ? "central" : "alphabetic"}" style="${esc2(style)}">${content}</text>`;
    }
    function node(n) {
      let content = "";
      const type = n.type;
      if (type === "group") content = children(n.children);
      else if (type === "text")
        content = browserText ? nativeText(n) : `${n.shadow ? `<g fill="${esc2(n.shadow.fill)}">${glyphs(n, true)}</g>` : ""}<g fill="${esc2(n.fill ?? "#111111")}">${glyphs(n)}</g>`;
      else if (type === "svg")
        content = `<svg x="${n.x}" y="${n.y}" width="${n.width}" height="${n.height}" viewBox="${n.viewBox.join(" ")}" overflow="visible">${n.markup}</svg>`;
      else {
        const names = {
          rect: ["x", "y", "width", "height"],
          line: ["x1", "y1", "x2", "y2"],
          path: ["d"]
        }[type];
        if (!names) throw new Error(`Unknown node ${type}`);
        content = `<${type}${names.map((k) => attr(k, n[k])).join("")}${attr("fill", n.fill ?? "none")}${attr("stroke", n.stroke ?? "none")}${attr("stroke-width", n.strokeWidth ?? 1)}/>`;
      }
      let clip2 = "";
      if (n.clip) {
        const id = `${prefix}-clip-${clipCount++}`;
        clips.push(
          `<clipPath id="${id}"><rect x="${n.clip[0]}" y="${n.clip[1]}" width="${n.clip[2]}" height="${n.clip[3]}"/></clipPath>`
        );
        clip2 = ` clip-path="url(#${id})"`;
      }
      return `<g data-node-id="${esc2(n.id ?? "")}"${n.transform ? ` transform="matrix(${n.transform.join(" ")})"` : ""}${attr("opacity", n.opacity)}${clip2}>${content}</g>`;
    }
    const body = children(page.children);
    const defs = (sharedKeys || browserText ? "" : glyphDefinitions(keys, outlines)) + clips.join("");
    return `<svg xmlns="http://www.w3.org/2000/svg" width="${page.width}" height="${page.height}" viewBox="0 0 ${page.width} ${page.height}" role="${browserText ? "group" : "img"}" aria-label="${esc2(page.name ?? "Book page")}"><defs>${defs}</defs>${body}</svg>`;
  }
  function glyphDefinitions(keys, outlines) {
    return [...keys].map(([key, id]) => `<path id="${id}" d="${esc2(outlines.get(key).d)}"/>`).join("");
  }

  // engine/scene/inspector.js
  function formatCodePoint(ch) {
    const cp = ch?.codePointAt?.(0);
    if (cp == null) return "";
    return `U+${cp.toString(16).toUpperCase().padStart(4, "0")}`;
  }
  function collectSceneInspectorItems(scene) {
    const pages = scene?.pages;
    if (!Array.isArray(pages) || !pages.length) return [];
    const items = [];
    const visitNodes = (nodes, pageIndex) => {
      for (const node of nodes ?? []) {
        if (node.type === "text" && (node.missingClusters?.length || node.substitutions?.length)) {
          const chars = previewCharacters(node);
          const source = node.source ?? null;
          for (const entry of chars) {
            if (entry.missing) {
              items.push({
                kind: "missing",
                character: entry.character,
                displayCharacter: "\u3007",
                codePoint: formatCodePoint(entry.character),
                targetCodePoint: null,
                font: node.font ?? "",
                pageIndex,
                pageLabel: `Pg ${pageIndex + 1}`,
                file: source?.file ?? null,
                line: Number.isInteger(source?.line) ? source.line : null,
                charIndex: Number.isInteger(source?.charIndex) ? source.charIndex : null,
                ...source?.noteKind ? { noteKind: source.noteKind } : {},
                ...Number.isInteger(source?.noteIndex) ? { noteIndex: source.noteIndex } : {},
                ...source?.side ? { side: source.side } : {}
              });
            } else if (entry.displayCharacter !== entry.character) {
              items.push({
                kind: "substitution",
                character: entry.character,
                displayCharacter: entry.displayCharacter,
                codePoint: formatCodePoint(entry.character),
                targetCodePoint: formatCodePoint(entry.displayCharacter),
                font: node.font ?? "",
                pageIndex,
                pageLabel: `Pg ${pageIndex + 1}`,
                file: source?.file ?? null,
                line: Number.isInteger(source?.line) ? source.line : null,
                charIndex: Number.isInteger(source?.charIndex) ? source.charIndex : null,
                ...source?.noteKind ? { noteKind: source.noteKind } : {},
                ...Number.isInteger(source?.noteIndex) ? { noteIndex: source.noteIndex } : {},
                ...source?.side ? { side: source.side } : {}
              });
            }
          }
        }
        if (node.children?.length) {
          visitNodes(node.children, pageIndex);
        }
      }
    };
    pages.forEach((page, pageIndex) => {
      visitNodes(page.children, pageIndex);
    });
    return items;
  }

  // web/js/editor/source_sync.js
  var STOP_COMMANDS = Object.entries(commands_default).filter(([, spec]) => spec.type === "preamble" || spec.type === "block" || spec.type === "environment").map(([name]) => name);
  var STOP_LINE_RE = new RegExp(`^\\s*\\\\(?:${STOP_COMMANDS.join("|")})\\b`, "u");
  var WRAPPED_COMMANDS = /* @__PURE__ */ new Set(["dcol", "hcol", "lcol", "rcol", "m", "small", "sm", "juan", "section", "subsection", "col", "topbox"]);
  function splitLinesWithOffsets(docText) {
    const source = String(docText ?? "");
    const lines = [];
    let lineStart = 0;
    let lineNumber = 1;
    for (let i = 0; i < source.length; i += 1) {
      if (source[i] === "\n" || source[i] === "\r") {
        const lineEnd = i;
        if (source[i] === "\r" && source[i + 1] === "\n") {
          i += 1;
        }
        lines.push({
          lineNumber,
          start: lineStart,
          end: lineEnd,
          raw: source.slice(lineStart, lineEnd)
        });
        lineStart = i + 1;
        lineNumber += 1;
      }
    }
    lines.push({
      lineNumber,
      start: lineStart,
      end: source.length,
      raw: source.slice(lineStart)
    });
    return lines;
  }
  function getCommentIndex(lineRaw) {
    for (let i = 0; i < lineRaw.length; i += 1) {
      if (lineRaw[i] === "%" && !isEscaped(lineRaw, i)) {
        return i;
      }
    }
    return lineRaw.length;
  }
  var ASCII_WS_RE = /[ \t\r\n]/u;
  function skipBracketGroup(text, startIndex) {
    let i = startIndex;
    while (i < text.length && ASCII_WS_RE.test(text[i])) i += 1;
    if (text[i] !== "[") return startIndex;
    return parseBracketArgument(text, i)?.nextIndex ?? text.length;
  }
  function findBraceClose(text, openIndex) {
    return text[openIndex] === "{" ? findMatchingDelimiter(text, openIndex, "{", "}") : -1;
  }
  function isStopLine(uncommented) {
    const trimmed = uncommented.trim();
    return !trimmed || /^[{}]\s*$/u.test(trimmed) || STOP_LINE_RE.test(uncommented);
  }
  function scanPlainNonWhitespaceChars(docText, sliceStart, sliceEnd) {
    const out = [];
    let index = sliceStart;
    while (index < sliceEnd) {
      const codePoint = docText.codePointAt(index);
      const charStr = String.fromCodePoint(codePoint);
      const charEnd = index + charStr.length;
      if (!/\s/u.test(charStr)) {
        out.push({
          charIndex: out.length,
          from: index,
          to: charEnd,
          text: charStr
        });
      }
      index = charEnd;
    }
    return out;
  }
  function scanSidetextBracketSpans(docText, openBracketIndex, closeBracketIndex) {
    const result = { right: [], left: [] };
    let start = openBracketIndex + 1;
    let end = closeBracketIndex;
    while (start < end && ASCII_WS_RE.test(docText[start])) start += 1;
    while (end > start && ASCII_WS_RE.test(docText[end - 1])) end -= 1;
    if (start >= end) return result;
    if (docText[start] === "{") {
      const closeBrace = findBraceClose(docText, start);
      if (closeBrace !== -1 && closeBrace < end) {
        let after = closeBrace + 1;
        while (after < end && ASCII_WS_RE.test(docText[after])) after += 1;
        if (after === end) {
          result.right = scanPlainNonWhitespaceChars(docText, start + 1, closeBrace);
          return result;
        }
      }
    }
    let cursor = start;
    let firstSemi = -1;
    let hasColonBeforeSemi = false;
    for (let i = start; i < end; i += 1) {
      const ch = docText[i];
      if (ch === "{") break;
      if (ch === ":") hasColonBeforeSemi = true;
      if (ch === "," || ch === "\n") {
        firstSemi = i;
        break;
      }
    }
    if (firstSemi !== -1 && !hasColonBeforeSemi) {
      let probe = firstSemi + 1;
      while (probe < end && ASCII_WS_RE.test(docText[probe])) probe += 1;
      if (probe < end && docText[probe] === "{") {
        const closeBrace = findBraceClose(docText, probe);
        if (closeBrace !== -1 && closeBrace < end) {
          let after = closeBrace + 1;
          while (after < end && ASCII_WS_RE.test(docText[after])) after += 1;
          if (after === end) {
            result.right = scanPlainNonWhitespaceChars(docText, probe + 1, closeBrace);
            return result;
          }
        }
      }
      cursor = firstSemi + 1;
    }
    while (cursor < end) {
      while (cursor < end && (ASCII_WS_RE.test(docText[cursor]) || docText[cursor] === ",")) cursor += 1;
      if (cursor >= end) break;
      const keyStart = cursor;
      while (cursor < end && /[A-Za-z0-9_-]/u.test(docText[cursor])) cursor += 1;
      const key = docText.slice(keyStart, cursor).toLowerCase();
      while (cursor < end && ASCII_WS_RE.test(docText[cursor])) cursor += 1;
      if (cursor < end && docText[cursor] === ":") {
        cursor += 1;
        while (cursor < end && ASCII_WS_RE.test(docText[cursor])) cursor += 1;
        if (cursor < end && docText[cursor] === "{") {
          const closeBrace = findBraceClose(docText, cursor);
          if (closeBrace !== -1 && closeBrace < end) {
            if (key === "r" || key === "right") {
              result.right = scanPlainNonWhitespaceChars(docText, cursor + 1, closeBrace);
            } else if (key === "l" || key === "left") {
              result.left = scanPlainNonWhitespaceChars(docText, cursor + 1, closeBrace);
            }
            cursor = closeBrace + 1;
            continue;
          }
        }
      }
      while (cursor < end && docText[cursor] !== "," && docText[cursor] !== "\n") {
        if (docText[cursor] === "{") {
          const closeBrace = findBraceClose(docText, cursor);
          if (closeBrace !== -1 && closeBrace < end) {
            cursor = closeBrace + 1;
            continue;
          }
        }
        cursor += 1;
      }
    }
    return result;
  }
  function scanInlineSlice(docText, sliceStart, sliceEnd, lineEntries, entries, noteBuckets = null) {
    let lineCursor = 0;
    let cachedLineIndex = -1;
    let cachedCommentStart = -1;
    function getCommentStartForOffset(offset) {
      while (lineCursor < lineEntries.length - 1 && offset > lineEntries[lineCursor].end) {
        lineCursor += 1;
      }
      const line = lineEntries[lineCursor];
      if (!line || offset < line.start || offset > line.end) return -1;
      if (lineCursor !== cachedLineIndex) {
        cachedLineIndex = lineCursor;
        const commentRel = getCommentIndex(line.raw);
        cachedCommentStart = commentRel < line.raw.length ? line.start + commentRel : -1;
      }
      return cachedCommentStart;
    }
    let index = sliceStart;
    let pushupProbe = sliceStart;
    while (pushupProbe < sliceEnd && ASCII_WS_RE.test(docText[pushupProbe])) pushupProbe += 1;
    if (docText.slice(pushupProbe, sliceEnd).startsWith("\\pushup")) {
      let cursor = pushupProbe + "\\pushup".length;
      cursor = skipBracketGroup(docText, cursor);
      index = cursor;
    }
    while (index < sliceEnd) {
      const commentStart = getCommentStartForOffset(index);
      if (commentStart !== -1 && index >= commentStart) {
        const line = lineEntries[lineCursor];
        index = line ? line.end + 1 : index + 1;
        continue;
      }
      const ch = docText[index];
      if (ch === " " || ch === "	" || ch === "\n" || ch === "\r") {
        index += 1;
        continue;
      }
      if (ch === "\\" && index + 1 < sliceEnd && ESCAPABLE.has(docText[index + 1])) {
        const escapedChar = docText[index + 1];
        if (TRAILING_PUNCTUATION.has(escapedChar)) {
          if (entries.length) entries.at(-1).to = index + 2;
        } else {
          entries.push({
            charIndex: entries.length,
            from: index,
            to: index + 2,
            text: escapedChar
          });
        }
        index += 2;
        continue;
      }
      if (ch === "\\" && index + 1 < sliceEnd && /[A-Za-z]/u.test(docText[index + 1])) {
        const { name: cmdName, nextIndex: cursor0 } = readCommandName(docText, index + 1);
        let cursor = Math.min(cursor0, sliceEnd);
        if (cmdName === "nuotai") {
          entries.push({ charIndex: entries.length, from: index, to: cursor, text: "\u3000" });
          index = cursor;
          continue;
        }
        if (cmdName === "meta") {
          const afterBracket = skipBracketGroup(docText, cursor);
          entries.push({ charIndex: entries.length, from: index, to: afterBracket, text: "\\meta", isMeta: true });
          index = afterBracket;
          continue;
        }
        if (cmdName === "meipi" || cmdName === "sidenote") {
          cursor = skipBracketGroup(docText, cursor);
          while (cursor < sliceEnd && ASCII_WS_RE.test(docText[cursor])) cursor += 1;
          if (cursor < sliceEnd && docText[cursor] === "{") {
            const closeBrace = findBraceClose(docText, cursor);
            if (closeBrace !== -1 && closeBrace < sliceEnd) {
              if (noteBuckets) {
                const noteEntries = [];
                scanInlineSlice(docText, cursor + 1, closeBrace, lineEntries, noteEntries, null);
                if (cmdName === "meipi") noteBuckets.meipi.push(noteEntries);
                else noteBuckets.sidenote.push(noteEntries);
              }
              index = closeBrace + 1;
              continue;
            }
          }
          index = cursor;
          continue;
        }
        if (cmdName === "sidetext") {
          let probe = cursor;
          while (probe < sliceEnd && ASCII_WS_RE.test(docText[probe])) probe += 1;
          if (probe < sliceEnd && docText[probe] === "[") {
            const bracket = parseBracketArgument(docText, probe);
            if (bracket) {
              if (noteBuckets) {
                const closeBracket = bracket.nextIndex - 1;
                noteBuckets.sidetext.push(scanSidetextBracketSpans(docText, probe, closeBracket));
              }
              cursor = bracket.nextIndex;
            }
          }
          while (cursor < sliceEnd && ASCII_WS_RE.test(docText[cursor])) cursor += 1;
          index = docText[cursor] === "{" ? cursor + 1 : cursor;
          continue;
        }
        if (WRAPPED_COMMANDS.has(cmdName)) {
          cursor = skipBracketGroup(docText, cursor);
          while (cursor < sliceEnd && ASCII_WS_RE.test(docText[cursor])) cursor += 1;
          index = docText[cursor] === "{" ? cursor + 1 : cursor;
          continue;
        }
        index = skipBracketGroup(docText, cursor);
        continue;
      }
      if (ch === "{" || ch === "}") {
        index += 1;
        continue;
      }
      const codePoint = docText.codePointAt(index);
      const charStr = String.fromCodePoint(codePoint);
      const charEnd = index + charStr.length;
      if (TRAILING_PUNCTUATION.has(charStr)) {
        if (entries.length) {
          entries.at(-1).to = charEnd;
        }
      } else {
        entries.push({
          charIndex: entries.length,
          from: index,
          to: charEnd,
          text: charStr
        });
      }
      index = charEnd;
    }
  }
  function scanParagraphSourceSpans(docText, startLine, preSplitLines = null) {
    const empty = { body: [], meipi: [], sidenote: [], sidetext: [] };
    const lines = preSplitLines ?? splitLinesWithOffsets(docText);
    const startIdx = Math.max(0, Number(startLine) - 1);
    if (startIdx >= lines.length) return empty;
    const firstLine = lines[startIdx];
    const firstUncommented = firstLine.raw.slice(0, getCommentIndex(firstLine.raw));
    const cmdMatch = firstUncommented.match(
      /^\s*\\(juan|section|subsection|col|topbox)\b/u
    );
    if (cmdMatch) {
      const sliceStart = firstLine.start;
      let endIdx2 = startIdx;
      let cursor = sliceStart + firstUncommented.indexOf("\\" + cmdMatch[1]) + cmdMatch[1].length + 1;
      while (endIdx2 < lines.length) {
        const currentEnd = lines[endIdx2].end;
        const sub = docText.slice(sliceStart, currentEnd);
        let relCursor = cursor - sliceStart;
        relCursor = skipBracketGroup(sub, relCursor);
        while (relCursor < sub.length && ASCII_WS_RE.test(sub[relCursor])) relCursor += 1;
        if (sub[relCursor] === "{") {
          const closeRel = findBraceClose(sub, relCursor);
          if (closeRel !== -1) {
            const buckets2 = { body: [], meipi: [], sidenote: [], sidetext: [] };
            scanInlineSlice(
              docText,
              sliceStart + relCursor + 1,
              sliceStart + closeRel,
              lines.slice(startIdx, endIdx2 + 1),
              buckets2.body,
              buckets2
            );
            return buckets2;
          }
        }
        endIdx2 += 1;
      }
      return empty;
    }
    let endIdx = startIdx;
    let braceDepth = 0;
    for (let i = startIdx; i < lines.length; i += 1) {
      const raw = lines[i].raw;
      const uncommented = raw.slice(0, getCommentIndex(raw));
      if (i > startIdx) {
        if (!uncommented.trim() && raw.trim()) {
          endIdx = i;
          continue;
        }
        if (!uncommented.trim()) {
          break;
        }
        if (/^\}\s*$/u.test(uncommented.trim())) {
          break;
        }
        if (braceDepth === 0 && isStopLine(uncommented)) {
          break;
        }
      }
      for (let c = 0; c < uncommented.length; c += 1) {
        if (isEscaped(uncommented, c)) continue;
        if (uncommented[c] === "{") braceDepth += 1;
        else if (uncommented[c] === "}") braceDepth = Math.max(0, braceDepth - 1);
      }
      endIdx = i;
    }
    const buckets = { body: [], meipi: [], sidenote: [], sidetext: [] };
    scanInlineSlice(
      docText,
      lines[startIdx].start,
      lines[endIdx].end,
      lines.slice(startIdx, endIdx + 1),
      buckets.body,
      buckets
    );
    return buckets;
  }
  function scanParagraphCharOffsets(docText, startLine, preSplitLines = null) {
    return scanParagraphSourceSpans(docText, startLine, preSplitLines).body;
  }
  function findParagraphsForEditorRange(docText, selFrom, selTo) {
    const from = Math.min(selFrom, selTo);
    const to = Math.max(selFrom, selTo);
    const lines = splitLinesWithOffsets(docText);
    const results = [];
    const visitedStartLines = /* @__PURE__ */ new Set();
    let i = 0;
    while (i < lines.length) {
      const line = lines[i];
      const uncommented = line.raw.slice(0, getCommentIndex(line.raw));
      const trimmed = uncommented.trim();
      if (!trimmed) {
        i += 1;
        continue;
      }
      const cmdMatch = uncommented.match(
        /^\s*\\(juan|section|subsection|col|topbox)\b/u
      );
      if (cmdMatch) {
        const startLine2 = line.lineNumber;
        if (!visitedStartLines.has(startLine2)) {
          visitedStartLines.add(startLine2);
          const entries = scanParagraphCharOffsets(docText, startLine2);
          const hasMeta = entries.some((e) => e.isMeta);
          for (const entry of entries) {
            if (entry.to > from && entry.from < to) {
              if (entry.isMeta || hasMeta) {
                results.push({ line: startLine2, charIndex: null });
              } else {
                results.push({ line: startLine2, charIndex: entry.charIndex });
              }
            }
          }
        }
        i += 1;
        continue;
      }
      if (isStopLine(uncommented)) {
        if (/^\s*\\(?:setup|fontsetup|geometry|layoutsetup|metadata|banxinsetup|titlepagesetup|sectionsetup|subsectionsetup|profilesetup)\b/u.test(uncommented)) {
          let bracketDepth = 0;
          for (; i < lines.length; i += 1) {
            const u = lines[i].raw.slice(0, getCommentIndex(lines[i].raw));
            for (let c = 0; c < u.length; c += 1) {
              if (isEscaped(u, c)) continue;
              if (u[c] === "[") bracketDepth += 1;
              else if (u[c] === "]") bracketDepth -= 1;
            }
            if (bracketDepth <= 0) {
              i += 1;
              break;
            }
          }
          continue;
        }
        i += 1;
        continue;
      }
      const startLine = line.lineNumber;
      let endIdx = i;
      let braceDepth = 0;
      for (let j = i; j < lines.length; j += 1) {
        const raw = lines[j].raw;
        const u = raw.slice(0, getCommentIndex(raw));
        if (j > i) {
          if (!u.trim() && raw.trim()) {
            endIdx = j;
            continue;
          }
          if (!u.trim()) break;
          if (braceDepth === 0 && isStopLine(u)) break;
        }
        for (let c = 0; c < u.length; c += 1) {
          if (isEscaped(u, c)) continue;
          if (u[c] === "{") braceDepth += 1;
          else if (u[c] === "}") braceDepth = Math.max(0, braceDepth - 1);
        }
        endIdx = j;
      }
      const blockStart = lines[i].start;
      const blockEnd = lines[endIdx].end;
      if (blockEnd >= from && blockStart <= to && !visitedStartLines.has(startLine)) {
        visitedStartLines.add(startLine);
        const spans = scanParagraphSourceSpans(docText, startLine, lines);
        for (const entry of spans.body) {
          if (entry.to > from && entry.from < to) {
            results.push({ line: startLine, charIndex: entry.charIndex });
          }
        }
        spans.meipi.forEach((noteEntries, noteIndex) => {
          for (const entry of noteEntries) {
            if (entry.to > from && entry.from < to) {
              results.push({ line: startLine, charIndex: entry.charIndex, noteKind: "meipi", noteIndex });
            }
          }
        });
        spans.sidenote.forEach((noteEntries, noteIndex) => {
          for (const entry of noteEntries) {
            if (entry.to > from && entry.from < to) {
              results.push({ line: startLine, charIndex: entry.charIndex, noteKind: "sidenote", noteIndex });
            }
          }
        });
        spans.sidetext.forEach((st, noteIndex) => {
          for (const side of ["right", "left"]) {
            for (const entry of st[side] ?? []) {
              if (entry.to > from && entry.from < to) {
                results.push({ line: startLine, charIndex: entry.charIndex, noteKind: "sidetext", noteIndex, side });
              }
            }
          }
        });
      }
      i = endIdx + 1;
    }
    return results;
  }

  // web/js/preview/debug_overlay.js
  var OVERLAY_COLORS = Object.freeze({
    margin: "rgba(59, 130, 246, 0.55)",
    frame: "rgba(16, 185, 129, 0.65)",
    banxin: "rgba(168, 85, 247, 0.6)",
    majorGrid: "rgba(14, 165, 233, 0.45)",
    halfGrid: "rgba(14, 165, 233, 0.25)",
    rowGrid: "rgba(14, 165, 233, 0.28)",
    reservedFill: "rgba(245, 158, 11, 0.12)",
    reservedStroke: "rgba(245, 158, 11, 0.7)",
    centerGuide: "rgba(236, 72, 153, 0.42)",
    cellBox: "rgba(239, 68, 68, 0.55)"
  });
  function svgLine(x1, y1, x2, y2, stroke, strokeWidth = 0.75, dash = "") {
    const dashAttr = dash ? ` stroke-dasharray="${dash}"` : "";
    return `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${stroke}" stroke-width="${strokeWidth}"${dashAttr} />`;
  }
  function svgRect(x, y, w, h, fill, stroke, strokeWidth = 0.75, dash = "") {
    const dashAttr = dash ? ` stroke-dasharray="${dash}"` : "";
    return `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${strokeWidth}"${dashAttr} />`;
  }
  function renderSubPageOverlays(pageModel, offsetX, offsetY, parentContext, opts, out) {
    if (!pageModel || pageModel.titleLayout) return;
    const context = pageModel.context ?? parentContext;
    const { grid: G } = context;
    const pageWidth = pageModel.width ?? G.majorColumnCount * 2 * G.cellWidth;
    const normalTop = G.normalStartRow * G.cellHeight;
    if (opts.reserved && G.reserveRows > 0) {
      out.push(svgRect(offsetX, offsetY, pageWidth, normalTop, OVERLAY_COLORS.reservedFill, "none", 0));
      out.push(svgLine(offsetX, offsetY + normalTop, offsetX + pageWidth, offsetY + normalTop, OVERLAY_COLORS.reservedStroke, 1, "4 2"));
    }
    const borderColumns = pageModel.borderColumns ?? [];
    if (opts.grid) {
      for (let m = 0; m < G.majorColumnCount; m += 1) {
        const major = m * 2;
        const borderColumn = borderColumns.find((col) => col.pageMajorColumn === major) ?? null;
        const metrics = getBorderColumnContentMetrics(context, borderColumn);
        const leftIdx = majorColumnToLeftIndex(context, major);
        const colLeft = offsetX + leftIdx * G.cellWidth;
        const colMid = colLeft + G.cellWidth;
        const colRight = colLeft + 2 * G.cellWidth;
        const colTop = offsetY + metrics.contentTop;
        const colBottom = offsetY + metrics.contentBottom;
        out.push(svgLine(colLeft, colTop, colLeft, colBottom, OVERLAY_COLORS.majorGrid, 0.85));
        out.push(svgLine(colMid, colTop, colMid, colBottom, OVERLAY_COLORS.halfGrid, 0.6, "2 2"));
        if (leftIdx + 2 === G.majorColumnCount * 2) {
          out.push(svgLine(colRight, colTop, colRight, colBottom, OVERLAY_COLORS.majorGrid, 0.85));
        }
        for (let row = 0; row <= metrics.logicalRowCount; row += 1) {
          const y = colTop + row * metrics.rowHeight;
          out.push(svgLine(colLeft, y, colRight, y, OVERLAY_COLORS.rowGrid, 0.65));
        }
      }
    }
    if (opts.guides) {
      for (let m = 0; m < G.majorColumnCount; m += 1) {
        const major = m * 2;
        const borderColumn = borderColumns.find((col) => col.pageMajorColumn === major) ?? null;
        const metrics = getBorderColumnContentMetrics(context, borderColumn);
        const leftIdx = majorColumnToLeftIndex(context, major);
        const colLeft = offsetX + leftIdx * G.cellWidth;
        const colRight = colLeft + 2 * G.cellWidth;
        const cx = colLeft + G.cellWidth;
        const colTop = offsetY + metrics.contentTop;
        const colBottom = offsetY + metrics.contentBottom;
        out.push(svgLine(cx, colTop, cx, colBottom, OVERLAY_COLORS.centerGuide, 0.65, "3 3"));
        for (let row = 0; row < metrics.logicalRowCount; row += 1) {
          const cy = colTop + (row + 0.5) * metrics.rowHeight;
          out.push(svgLine(colLeft, cy, colRight, cy, OVERLAY_COLORS.centerGuide, 0.5, "1 3"));
        }
      }
    }
    if (opts.cells) {
      for (const s of pageModel.segments ?? []) {
        if (s.image) {
          const img = s.image;
          out.push(svgRect(offsetX + img.left, offsetY + img.top, img.width, img.height, "none", OVERLAY_COLORS.cellBox, 0.75));
          continue;
        }
        for (const p of s.placements ?? []) {
          const full = p.kind === "full";
          const major = s.startMajorColumn + (full ? p.majorColumn : p.column - p.column % 2);
          const box = getPlacementBoxMetrics(context, pageModel.borderColumns, major, p.row);
          const left2 = (full ? majorColumnToLeftIndex(context, major) : rightColumnToLeftIndex(context, s.startMajorColumn + p.column)) * G.cellWidth;
          const w = G.cellWidth * (full ? 2 : 1);
          out.push(svgRect(offsetX + left2, offsetY + box.top, w, box.height, "none", OVERLAY_COLORS.cellBox, 0.65));
        }
      }
    }
  }
  function buildPageDebugOverlayMarkup(page, layoutItem, fallbackContext, debugOptions) {
    if (!debugOptions?.enabled || !page) return "";
    const opts = {
      cells: Boolean(debugOptions.cells),
      grid: Boolean(debugOptions.grid),
      margins: Boolean(debugOptions.margins),
      reserved: Boolean(debugOptions.reserved),
      guides: Boolean(debugOptions.guides)
    };
    if (!opts.cells && !opts.grid && !opts.margins && !opts.reserved && !opts.guides) {
      return "";
    }
    const context = layoutItem?.context ?? fallbackContext ?? createLayoutContext();
    const { leaf: L } = context;
    const out = [];
    if (opts.margins) {
      const contentW = layoutItem ? layoutItem.width : Math.max(0, page.width - 2 * L.leafMarginSide);
      const contentH = layoutItem ? layoutItem.height : Math.max(0, page.height - L.leafMarginTop - L.leafMarginBottom);
      out.push(svgRect(L.leafMarginSide, L.leafMarginTop, contentW, contentH, "none", OVERLAY_COLORS.margin, 0.9, "4 3"));
      if (layoutItem?.type === "folio" && layoutItem.banxin) {
        const b = layoutItem.banxin;
        out.push(svgRect(L.leafMarginSide + b.left, L.leafMarginTop + b.top, b.width, b.height, "none", OVERLAY_COLORS.banxin, 0.9, "3 2"));
      }
      if (layoutItem?.type === "folio") {
        const leftW = layoutItem.leftPage.width;
        const rightX = L.leafMarginSide + leftW + layoutItem.gapWidth;
        out.push(svgRect(L.leafMarginSide, L.leafMarginTop, leftW, layoutItem.leftPage.height, "none", OVERLAY_COLORS.frame, 0.85));
        out.push(svgRect(rightX, L.leafMarginTop, layoutItem.rightPage.width, layoutItem.rightPage.height, "none", OVERLAY_COLORS.frame, 0.85));
      }
    }
    if (layoutItem) {
      if (layoutItem.type === "page") {
        renderSubPageOverlays(layoutItem.pageModel, L.leafMarginSide, L.leafMarginTop, context, opts, out);
      } else if (layoutItem.type === "title-folio") {
        const rightX = L.leafMarginSide + layoutItem.leftPageWidth + layoutItem.gapWidth;
        renderSubPageOverlays(layoutItem.rightPage, rightX, L.leafMarginTop, context, opts, out);
      } else if (layoutItem.type === "folio") {
        const rightX = L.leafMarginSide + layoutItem.leftPage.width + layoutItem.gapWidth;
        renderSubPageOverlays(layoutItem.rightPage, rightX, L.leafMarginTop, context, opts, out);
        renderSubPageOverlays(layoutItem.leftPage, L.leafMarginSide, L.leafMarginTop, context, opts, out);
      }
    }
    if (!out.length) return "";
    return out.join("");
  }

  // web/js/editor/font_setup_edit.js
  var RESERVED_FONT_ALIASES = /* @__PURE__ */ new Set(["ouyang", "fangsong"]);
  function computeLineStarts(text) {
    const starts = [0];
    for (let i = 0; i < text.length; i += 1) {
      if (text[i] === "\n") {
        starts.push(i + 1);
      }
    }
    return starts;
  }
  function readBalancedBracket(text, openBracketPos) {
    let bracketDepth = 1;
    let braceDepth = 0;
    let pos = openBracketPos + 1;
    while (pos < text.length && bracketDepth > 0) {
      const ch = text[pos];
      if (ch === "%") {
        const nl = text.indexOf("\n", pos);
        pos = nl === -1 ? text.length : nl + 1;
        continue;
      }
      if (ch === "\\") {
        pos += 2;
        continue;
      }
      if (ch === "{") {
        braceDepth += 1;
      } else if (ch === "}") {
        braceDepth = Math.max(0, braceDepth - 1);
      } else if (ch === "[" && braceDepth === 0) {
        bracketDepth += 1;
      } else if (ch === "]" && braceDepth === 0) {
        bracketDepth -= 1;
        if (bracketDepth === 0) {
          return { bodyStartOffset: openBracketPos + 1, bodyEndOffset: pos, endOffset: pos + 1 };
        }
      }
      pos += 1;
    }
    return null;
  }
  function findAllFontSetupBlocks(sourceText) {
    const text = String(sourceText ?? "");
    const lineStarts = computeLineStarts(text);
    const lines = text.split("\n");
    const blocks = [];
    let skipUntilOffset = 0;
    for (let lineIdx = 0; lineIdx < lines.length; lineIdx += 1) {
      const startOffset = lineStarts[lineIdx];
      if (startOffset < skipUntilOffset) continue;
      const plain = stripLineComment(lines[lineIdx]);
      const match = plain.match(/^\s*\\setup\s*\[\s*font\s*\]\s*(?:\[\s*([\p{L}_][\p{L}\p{N}_-]*)\s*\]\s*)?\[/u);
      if (!match) continue;
      const alias = match[1] ?? null;
      const openPos = startOffset + match[0].length - 1;
      const parsed = readBalancedBracket(text, openPos);
      if (!parsed) continue;
      blocks.push({
        alias,
        startOffset,
        bodyStartOffset: parsed.bodyStartOffset,
        bodyEndOffset: parsed.bodyEndOffset,
        endOffset: parsed.endOffset,
        bodyText: text.slice(parsed.bodyStartOffset, parsed.bodyEndOffset)
      });
      skipUntilOffset = parsed.endOffset;
    }
    return blocks;
  }
  function hasFontSetupBlock(sourceText) {
    return findAllFontSetupBlocks(sourceText).length > 0;
  }
  function getConfiguredInstalledFonts(sourceText) {
    const configured = /* @__PURE__ */ new Map();
    const blocks = findAllFontSetupBlocks(sourceText);
    for (const block of blocks) {
      if (!block.alias) continue;
      const inner = block.bodyText.split(/\r\n|\r|\n/u).map((line) => stripLineComment(line)).join("\n");
      const installedMatch = inner.match(/\binstalled\s*:\s*\{([^{}]+)\}/u);
      if (installedMatch) {
        const ps = installedMatch[1].replace(/\\([\\{}%])/gu, "$1").trim();
        if (ps && !configured.has(ps)) {
          configured.set(ps, block.alias);
        }
      }
    }
    return configured;
  }
  function makeUniqueFontAlias(postscriptName, existingAliases = RESERVED_FONT_ALIASES) {
    let base = String(postscriptName ?? "").toLowerCase().replace(/[^a-z0-9]+/gu, "-").replace(/^-+|-+$/gu, "");
    if (!base) base = "font";
    if (/^[0-9]/u.test(base)) base = `font-${base}`;
    if (!existingAliases.has(base)) return base;
    let suffix = 2;
    while (existingAliases.has(`${base}-${suffix}`)) {
      suffix += 1;
    }
    return `${base}-${suffix}`;
  }
  function escapeCtexBraceValue(value) {
    return String(value ?? "").replace(/([\\{}%])/gu, "\\$1");
  }
  function buildNamedFontSetupBlock(alias, { postscriptName, chineseName = "", englishName = "" }) {
    const zh = String(chineseName ?? "").trim();
    const en = String(englishName ?? "").trim();
    let commentLine = "";
    if (zh && en && zh !== en) {
      commentLine = `% ${zh} / ${en}
`;
    } else if (zh || en) {
      commentLine = `% ${zh || en}
`;
    }
    const escapedPs = escapeCtexBraceValue(postscriptName);
    const headPrefix = `${commentLine}\\setup[font][`;
    const text = `${headPrefix}${alias}][
  installed: {${escapedPs}}
]
`;
    return {
      text,
      aliasOffsetInEntry: headPrefix.length
    };
  }
  function upsertFontSetupEntry(sourceText, fontInfo) {
    const text = String(sourceText ?? "");
    const blocks = findAllFontSetupBlocks(text);
    const existingAliases = new Set(RESERVED_FONT_ALIASES);
    for (const b of blocks) {
      if (b.alias) existingAliases.add(b.alias);
    }
    const alias = makeUniqueFontAlias(fontInfo.postscriptName, existingAliases);
    const entry = buildNamedFontSetupBlock(alias, fontInfo);
    if (blocks.length > 0) {
      const lastBlock = blocks[blocks.length - 1];
      let insertAt2 = lastBlock.endOffset;
      if (text[insertAt2] === "\r" && text[insertAt2 + 1] === "\n") insertAt2 += 2;
      else if (text[insertAt2] === "\n") insertAt2 += 1;
      const prefix2 = insertAt2 > 0 && text[insertAt2 - 1] !== "\n" ? "\n\n" : "\n";
      const needsTrailingGap2 = insertAt2 < text.length && text[insertAt2] !== "\n";
      const suffix2 = needsTrailingGap2 ? "\n" : "";
      const insertion2 = `${prefix2}${entry.text}${suffix2}`;
      const nextText2 = text.slice(0, insertAt2) + insertion2 + text.slice(insertAt2);
      const aliasFrom2 = insertAt2 + prefix2.length + entry.aliasOffsetInEntry;
      return {
        nextText: nextText2,
        alias,
        aliasFrom: aliasFrom2,
        aliasTo: aliasFrom2 + alias.length,
        createdBlock: false
      };
    }
    const lines = text.split("\n");
    let insertLineIdx = 0;
    while (insertLineIdx < lines.length && /^\s*%/.test(lines[insertLineIdx])) {
      insertLineIdx += 1;
    }
    const lineStarts = computeLineStarts(text);
    const insertAt = insertLineIdx < lineStarts.length ? lineStarts[insertLineIdx] : text.length;
    const needsTrailingGap = insertAt < text.length && text[insertAt] !== "\n";
    const prefix = insertAt > 0 && text[insertAt - 1] !== "\n" ? "\n" : "";
    const suffix = needsTrailingGap ? "\n" : "";
    const insertion = `${prefix}${entry.text}${suffix}`;
    const nextText = text.slice(0, insertAt) + insertion + text.slice(insertAt);
    const aliasFrom = insertAt + prefix.length + entry.aliasOffsetInEntry;
    return {
      nextText,
      alias,
      aliasFrom,
      aliasTo: aliasFrom + alias.length,
      createdBlock: true
    };
  }

  // web/js/editor/fishtail_setup_edit.js
  var RESERVED_FISHTAIL_NAMES = /* @__PURE__ */ new Set([
    "none",
    "black",
    "white",
    "flower",
    "flower-solid"
  ]);
  function computeLineStarts2(text) {
    const starts = [0];
    for (let i = 0; i < text.length; i += 1) {
      if (text[i] === "\n") {
        starts.push(i + 1);
      }
    }
    return starts;
  }
  function collectTopLevelNames(bodyText) {
    const names = new Set(RESERVED_FISHTAIL_NAMES);
    let bracketDepth = 0;
    let braceDepth = 0;
    let token = "";
    const lines = bodyText.split(/\r\n|\r|\n/u);
    for (const line of lines) {
      const plain = stripLineComment(line);
      for (let i = 0; i < plain.length; i += 1) {
        const ch = plain[i];
        if (isEscaped(plain, i)) {
          token = "";
          continue;
        }
        if (ch === "{") {
          braceDepth += 1;
          token = "";
        } else if (ch === "}") {
          braceDepth = Math.max(0, braceDepth - 1);
          token = "";
        } else if (ch === "[" && braceDepth === 0) {
          if (bracketDepth === 0 && token.trim()) {
            names.add(token.trim());
          }
          bracketDepth += 1;
          token = "";
        } else if (ch === "]" && braceDepth === 0) {
          bracketDepth = Math.max(0, bracketDepth - 1);
          token = "";
        } else if (bracketDepth === 0 && braceDepth === 0 && /[\p{L}\p{N}_-]/u.test(ch)) {
          token += ch;
        } else if (bracketDepth === 0 && braceDepth === 0 && /\s/u.test(ch)) {
        } else {
          token = "";
        }
      }
      token = "";
    }
    return names;
  }
  function findFishtailSetupBlock(sourceText) {
    const text = String(sourceText ?? "");
    const lineStarts = computeLineStarts2(text);
    const lines = text.split("\n");
    for (let lineIdx = 0; lineIdx < lines.length; lineIdx += 1) {
      const raw = lines[lineIdx];
      const plain = stripLineComment(raw);
      const match = plain.match(/^\s*\\setup\s*\[\s*fishtail\s*\]\s*\[/u);
      if (!match) continue;
      const startOffset = lineStarts[lineIdx];
      const bodyStartOffset = startOffset + match[0].length;
      let bracketDepth = 1;
      let braceDepth = 0;
      let pos = bodyStartOffset;
      while (pos < text.length && bracketDepth > 0) {
        const ch = text[pos];
        if (ch === "%") {
          const nl = text.indexOf("\n", pos);
          pos = nl === -1 ? text.length : nl + 1;
          continue;
        }
        if (ch === "\\") {
          pos += 2;
          continue;
        }
        if (ch === "{") {
          braceDepth += 1;
        } else if (ch === "}") {
          braceDepth = Math.max(0, braceDepth - 1);
        } else if (ch === "[" && braceDepth === 0) {
          bracketDepth += 1;
        } else if (ch === "]" && braceDepth === 0) {
          bracketDepth -= 1;
          if (bracketDepth === 0) {
            const bodyEndOffset = pos;
            const bodyText = text.slice(bodyStartOffset, bodyEndOffset);
            return {
              startOffset,
              bodyStartOffset,
              bodyEndOffset,
              endOffset: pos + 1,
              existingNames: collectTopLevelNames(bodyText)
            };
          }
        }
        pos += 1;
      }
    }
    return null;
  }
  function findBanxinSetupBlockStart(sourceText) {
    const text = String(sourceText ?? "");
    const lineStarts = computeLineStarts2(text);
    const lines = text.split("\n");
    for (let lineIdx = 0; lineIdx < lines.length; lineIdx += 1) {
      const plain = stripLineComment(lines[lineIdx]);
      if (/^\s*\\setup\s*\[\s*banxin\s*\]\s*\[/u.test(plain)) {
        return lineStarts[lineIdx];
      }
    }
    return null;
  }
  function hasFishtailSetupBlock(sourceText) {
    return findFishtailSetupBlock(sourceText) !== null;
  }
  function hasBanxinSetupBlock(sourceText) {
    return findBanxinSetupBlockStart(sourceText) !== null;
  }
  function sanitizeFishtailAlias(rawName) {
    const cleaned = String(rawName ?? "").trim().replace(/\s+/gu, "-").replace(/[^\p{L}\p{N}_-]/gu, "");
    return cleaned || "custom";
  }
  function makeUniqueFishtailAlias(rawName, existingNames) {
    const base = sanitizeFishtailAlias(rawName);
    if (!existingNames.has(base)) return base;
    let index = 2;
    while (existingNames.has(`${base}-${index}`)) {
      index += 1;
    }
    return `${base}-${index}`;
  }
  function formatNum(value, maxDecimals = 2) {
    const fixed = Number(value).toFixed(maxDecimals);
    return fixed.replace(/(\.\d*?[1-9])0+$/u, "$1").replace(/\.0+$/u, "");
  }
  function formatFishtailProps(spec = {}) {
    const shape = SHAPE_DEFAULTS[spec.shape] ? spec.shape : "plain";
    const defaults = SHAPE_DEFAULTS[shape];
    const fill = spec.fill === "none" ? "none" : "solid";
    const noDecorations = shape === "crown" || shape === "vase";
    const props = [`shape: .${shape}`];
    if (fill !== "solid") {
      props.push(`fill: .${fill}`);
    }
    let cutout = typeof spec.cutout === "string" ? spec.cutout : "none";
    if (noDecorations || fill === "solid" && (cutout === "corner-arc" || cutout === "arc")) {
      cutout = "none";
    }
    if (cutout !== "none") {
      props.push(`cutout: .${cutout}`);
    }
    if (spec.topLine === true) {
      props.push("topline: true");
    }
    if (spec.bottomLine === false) {
      props.push("bottomline: false");
    }
    const topGap = Number.isFinite(spec.topGap) ? Number(spec.topGap) : 1;
    const bottomGap = Number.isFinite(spec.bottomGap) ? Number(spec.bottomGap) : 1;
    const topDiff = Math.abs(topGap - 1) > 5e-3;
    const botDiff = Math.abs(bottomGap - 1) > 5e-3;
    if (topDiff || botDiff) {
      if (Math.abs(topGap - bottomGap) <= 5e-3) {
        props.push(`gap: ${formatNum(topGap, 2)}`);
      } else {
        if (topDiff) props.push(`topgap: ${formatNum(topGap, 2)}`);
        if (botDiff) props.push(`bottomgap: ${formatNum(bottomGap, 2)}`);
      }
    }
    if (Number.isFinite(spec.high) && Math.abs(Number(spec.high) - defaults.high) > 5e-3) {
      props.push(`high: ${formatNum(spec.high, 2)}`);
    }
    if (Number.isFinite(spec.low) && Math.abs(Number(spec.low) - defaults.low) > 5e-3) {
      props.push(`low: ${formatNum(spec.low, 2)}`);
    }
    if (SHAPES_WITH_MID.has(shape) && Number.isFinite(spec.mid) && Number.isFinite(defaults.mid) && Math.abs(Number(spec.mid) - defaults.mid) > 5e-3) {
      props.push(`mid: ${formatNum(spec.mid, 2)}`);
    }
    if (spec.topCircle && !noDecorations) {
      const tcObj = typeof spec.topCircle === "object" ? spec.topCircle : {};
      const radius2 = Number.isFinite(tcObj.radius) ? Number(tcObj.radius) : DEFAULT_TOPCIRCLE_RADIUS;
      const height = Number.isFinite(tcObj.height) ? Number(tcObj.height) : DEFAULT_TOPCIRCLE_HEIGHT;
      const customRadius = Math.abs(radius2 - DEFAULT_TOPCIRCLE_RADIUS) > 5e-3;
      const customHeight = Math.abs(height - DEFAULT_TOPCIRCLE_HEIGHT) > 5e-3;
      if (customRadius || customHeight) {
        const inner = [];
        if (customRadius) inner.push(`radius: ${formatNum(radius2, 2)}`);
        if (customHeight) inner.push(`height: ${formatNum(height, 2)}`);
        props.push(`topcircle[${inner.join(", ")}]`);
      } else {
        props.push("topcircle: true");
      }
    }
    return props;
  }
  function buildFishtailEntryLines(alias, spec, indent = "  ") {
    const props = formatFishtailProps(spec);
    const bodyLines = props.map((p) => `${indent}  ${p}`).join("\n");
    const text = `${indent}${alias}[
${bodyLines}
${indent}]
`;
    return {
      text,
      aliasOffsetInEntry: indent.length
    };
  }
  function upsertFishtailSetupEntry(sourceText, entrySpec = {}) {
    const text = String(sourceText ?? "");
    const requestedName = entrySpec.name ?? "custom";
    const spec = entrySpec.spec ?? entrySpec;
    const block = findFishtailSetupBlock(text);
    if (block) {
      const alias2 = makeUniqueFishtailAlias(requestedName, block.existingNames);
      const entry2 = buildFishtailEntryLines(alias2, spec, "  ");
      const beforeClose = text.slice(block.bodyStartOffset, block.bodyEndOffset);
      const needsLeadingNewline = beforeClose.length > 0 && !beforeClose.endsWith("\n");
      const insertPrefix = needsLeadingNewline ? "\n" : "";
      const insertion2 = `${insertPrefix}${entry2.text}`;
      const insertAt2 = block.bodyEndOffset;
      const nextText2 = text.slice(0, insertAt2) + insertion2 + text.slice(insertAt2);
      const aliasFrom2 = insertAt2 + insertPrefix.length + entry2.aliasOffsetInEntry;
      return {
        nextText: nextText2,
        alias: alias2,
        aliasFrom: aliasFrom2,
        aliasTo: aliasFrom2 + alias2.length,
        createdBlock: false
      };
    }
    const alias = makeUniqueFishtailAlias(requestedName, RESERVED_FISHTAIL_NAMES);
    const entry = buildFishtailEntryLines(alias, spec, "  ");
    const banxinStart = findBanxinSetupBlockStart(text);
    let insertAt;
    if (banxinStart !== null) {
      insertAt = banxinStart;
    } else {
      const lines = text.split("\n");
      let insertLineIdx = 0;
      while (insertLineIdx < lines.length && /^\s*%/.test(lines[insertLineIdx])) {
        insertLineIdx += 1;
      }
      const lineStarts = computeLineStarts2(text);
      insertAt = insertLineIdx < lineStarts.length ? lineStarts[insertLineIdx] : text.length;
    }
    const needsTrailingGap = insertAt < text.length && text[insertAt] !== "\n";
    const prefix = insertAt > 0 && text[insertAt - 1] !== "\n" ? "\n" : "";
    const blockOpen = "\\setup[fishtail][\n";
    const blockClose = needsTrailingGap ? "]\n\n" : "]\n";
    const insertion = `${prefix}${blockOpen}${entry.text}${blockClose}`;
    const nextText = text.slice(0, insertAt) + insertion + text.slice(insertAt);
    const aliasFrom = insertAt + prefix.length + blockOpen.length + entry.aliasOffsetInEntry;
    return {
      nextText,
      alias,
      aliasFrom,
      aliasTo: aliasFrom + alias.length,
      createdBlock: true
    };
  }

  // web/js/preview/selection.js
  function previewTextModel(scene) {
    const entries = [], byId = /* @__PURE__ */ new Map(), flows = [];
    for (const page of scene.pages) {
      const nodes = /* @__PURE__ */ new Map();
      const visit = (items) => items.forEach((n) => {
        if (n.type === "text" && n.pdfSelectable !== false) nodes.set(n.id, n);
        visit(n.children ?? []);
      });
      visit(page.children);
      for (const flow of page.readingOrder ?? [{ kind: "body", nodes: [...nodes.keys()] }]) {
        const group = [];
        for (const id of flow.nodes) {
          const n = nodes.get(id);
          if (!n) continue;
          const entry = {
            id,
            index: entries.length,
            text: n.text,
            suffix: n.copySuffix ?? "",
            breakAfter: !!n.pdfParagraphEnd,
            line: sourceParagraph(n.source),
            source: n.source ?? null
          };
          entries.push(entry);
          byId.set(id, entry);
          group.push(entry);
        }
        if (group.length) flows.push({
          ...flow,
          entries: group,
          line: group.find((entry) => entry.line != null)?.line
        });
      }
    }
    flows.forEach((flow, i) => {
      const last = flow.entries.at(-1), next = flows[i + 1];
      if (flow.kind === "title" || next && (flow.line == null || flow.line !== next.line))
        last.breakAfter = true;
    });
    return { entries, byId };
  }
  var graphemes = new Intl.Segmenter(void 0, { granularity: "grapheme" });
  function snap(text, offset, end) {
    offset = Math.max(0, Math.min(text.length, offset));
    if (offset === 0 || offset === text.length) return offset;
    for (const part of graphemes.segment(text)) {
      const next = part.index + part.segment.length;
      if (offset > part.index && offset < next) return end ? next : part.index;
    }
    return offset;
  }
  function previewSelectionText(model, a, b) {
    if (a.index > b.index || a.index === b.index && a.offset > b.offset) [a, b] = [b, a];
    const parts = [];
    for (let i = a.index; i <= b.index; i++) {
      const n = model.entries[i];
      const start = snap(n.text, i === a.index ? a.offset : 0, false);
      const end = snap(n.text, i === b.index ? b.offset : n.text.length, true);
      if (end > start) parts.push(n.text.slice(start, end) + (end === n.text.length ? n.suffix : ""));
      if (i < b.index && n.breakAfter) parts.push("\n");
    }
    return parts.join("");
  }

  // web/js/editor/autocomplete_core.js
  var SETUP_TARGETS2 = Object.keys(SETUP_COMMANDS);
  var COMMAND_SNIPPETS = {
    setup: "\\setup[${1:layout}][${2}]",
    begin: "\\begin{${1:document}}",
    end: "\\end{${1:document}}",
    m: "\\m[${1:oc}]{${2}}",
    dcol: "\\dcol{${1}}",
    lcol: "\\lcol{${1}}",
    rcol: "\\rcol{${1}}",
    hcol: "\\hcol[.${1:left}]{${2}}",
    small: "\\small{${1}}",
    sm: "\\sm{${1}}",
    text: "\\text[${1}]",
    parlayout: "\\parlayout[${1}]",
    juan: "\\juan[${1}]{${2}}",
    section: "\\section{${1}}",
    subsection: "\\subsection{${1}}",
    useprofile: "\\useprofile[.${1}]",
    meta: "\\meta[.${1}]",
    image: "\\image[${1}]",
    input: "\\input{${1}}",
    include: "\\include{${1}}",
    tai: "\\tai{${1}}",
    meipi: "\\meipi[${1}]{${2}}",
    sidetext: "\\sidetext[{${1}}]{${2}}",
    sidenote: "\\sidenote[${1}]{${2}}"
  };
  var MARK_RATIO_ENTRIES = [
    { key: "x", kind: "scalar", detail: "right-edge ratio (0\u20131)" },
    { key: "y", kind: "scalar", detail: "vertical ratio" },
    { key: "size", kind: "scalar", detail: "size multiplier (> 0)" }
  ];
  var TEXT_KIND_ENTRIES = [
    { key: "font", kind: "scalar", detail: "font alias" },
    { key: "punctuation", kind: "block", detail: "x, y, size ratios" },
    { key: "annotation", kind: "block", detail: "x, y, size ratios" },
    { key: "normal", kind: "block", detail: "normal variant" },
    { key: "small", kind: "block", detail: "small variant" }
  ];
  var BLOCK_SCHEMAS = {
    geometry: [
      { key: "frame", kind: "block", detail: "frame dimensions & borders" }
    ],
    "geometry>frame": [
      { key: "width", kind: "scalar", detail: "frame width (mm | pt)" },
      { key: "height", kind: "scalar", detail: "frame height (mm | pt)" },
      { key: "bordergap", kind: "scalar", detail: "outer border gap (pt | mm)" },
      { key: "outerstroke", kind: "scalar", detail: "outer border width (pt)" },
      { key: "dividerstroke", kind: "scalar", detail: "column divider width (pt)" },
      { key: "simplestroke", kind: "scalar", detail: "simple border width (pt)" },
      { key: "topgap", kind: "scalar", detail: "top content gap (pt | mm)" },
      { key: "bottomgap", kind: "scalar", detail: "bottom content gap (pt | mm)" },
      { key: "margintop", kind: "scalar", detail: "top page margin (mm | pt)" },
      { key: "marginbottom", kind: "scalar", detail: "bottom page margin (mm | pt)" },
      { key: "marginside", kind: "scalar", detail: "side page margin (mm | pt)" },
      { key: "rulecolor", kind: "scalar", detail: ".black | .red | rgb[...] | cmyk[...]" },
      { key: "borderstyle", kind: "scalar", detail: ".all | .sides | .single" }
    ],
    layout: [
      { key: "format", kind: "scalar", detail: ".folio | .page" },
      { key: "leaffmt", kind: "scalar", detail: ".full | .shorthand" },
      { key: "dividers", kind: "scalar", detail: "true | false" },
      { key: "dualcolpadding", kind: "scalar", detail: "double-column padding" },
      { key: "dualcolgap", kind: "scalar", detail: "double-column gap" },
      { key: "grid", kind: "block", detail: "grid columns & rows" },
      { key: "text", kind: "block", detail: "font & mark ratios" }
    ],
    "layout>grid": [
      { key: "cols", kind: "scalar", detail: "major columns" },
      { key: "rows", kind: "scalar", detail: "rows per column" },
      { key: "reservedrows", kind: "scalar", detail: "reserved header rows" },
      { key: "reserverowplacement", kind: "scalar", detail: ".inside | .outside" },
      { key: "borderfromreserverows", kind: "scalar", detail: "true | false" }
    ],
    text: [
      { key: "font", kind: "scalar", detail: "shared font alias" },
      { key: "punctuation", kind: "block", detail: "shared x, y, size ratios" },
      { key: "annotation", kind: "block", detail: "shared x, y, size ratios" },
      { key: "full", kind: "block", detail: "full-column settings" },
      { key: "half", kind: "block", detail: "half-column settings" }
    ],
    "text>full": TEXT_KIND_ENTRIES,
    "text>half": TEXT_KIND_ENTRIES,
    "text>punctuation": [
      ...MARK_RATIO_ENTRIES,
      { key: "display", kind: "scalar", detail: "true | false" }
    ],
    "text>annotation": [
      ...MARK_RATIO_ENTRIES,
      { key: "boxwidth", kind: "scalar", detail: "enclosure box width ratio (0\u20131]" },
      { key: "leftx", kind: "scalar", detail: "left-side line X ratio (0\u20131)" },
      { key: "rightx", kind: "scalar", detail: "right-side line X ratio (0\u20131)" },
      { key: "linewidth", kind: "scalar", detail: "continuous line stroke width (pt)" },
      { key: "centersize", kind: "scalar", detail: ".c centered mark cell ratio (default 0.9)" },
      { key: "centeropacity", kind: "scalar", detail: ".c centered mark opacity 0\u20131 (default 0.5)" },
      { key: "stack", kind: "scalar", detail: "vertical stacking for l/r marks (.center | .below)" },
      { key: "stackgap", kind: "scalar", detail: "vertical gap between stacked l/r marks (default 1.5pt full / 0.75pt half)" },
      { key: "corner", kind: "block", detail: "four-corner tone circle offset & size", snippet: "corner[${1}]" }
    ],
    "text>annotation>corner": [
      { key: "x", kind: "scalar", detail: "horizontal offset from center (pt or 0\u20131 cell width ratio)" },
      { key: "y", kind: "scalar", detail: "vertical offset from center (pt or 0\u20131 cell height ratio)" },
      { key: "size", kind: "scalar", detail: "corner mark scale multiplier (default 0.85)" }
    ],
    "text>variant": [
      { key: "font", kind: "scalar", detail: "font alias" },
      { key: "size", kind: "scalar", detail: "font size (pt)" }
    ],
    banxin: [
      { key: "width", kind: "scalar", detail: "banxin width (pt | mm)" },
      { key: "ratios", kind: "scalar", detail: "part ratios (e.g. [2, 4, 2])" },
      { key: "text", kind: "block", detail: "banxin typography" },
      { key: "part", kind: "indexed", detail: "part[1][...]", snippet: "part[${1:1}][${2}]" }
    ],
    "banxin>text": [
      { key: "font", kind: "scalar", detail: "font alias" },
      { key: "full", kind: "block", detail: "full slot size" },
      { key: "half", kind: "block", detail: "half slot size" }
    ],
    "banxin>part": [
      { key: "tail", kind: "scalar", detail: ".none | .flower | .black | .white | .flower-solid | .flower-white | tail[...]" },
      { key: "xiangbi", kind: "scalar", detail: ".none | .thin | .thick | xiangbi[...]" },
      { key: "full", kind: "block", detail: "full-width slot" },
      { key: "both", kind: "block", detail: "both-side slot" },
      { key: "left", kind: "block", detail: "left slot" },
      { key: "right", kind: "block", detail: "right slot" }
    ],
    "banxin>part>xiangbi": [
      { key: "style", kind: "scalar", detail: ".none | .thin | .thick" },
      { key: "width", kind: "scalar", detail: "0.25 .banxin.width | 2 .geometry.outerstroke" }
    ],
    "banxin>part>tail": [
      { key: "top", kind: "scalar", detail: ".none | .flower | .black | .white | .flower-solid | .flower-white | top[...]" },
      { key: "bottom", kind: "scalar", detail: ".none | .flower | .black | .white | .flower-solid | .flower-white | bottom[...]" },
      { key: "shape", kind: "scalar", detail: ".plain | .concave | .convex | .crown | .vase | .flower | .flower-concave" },
      { key: "fill", kind: "scalar", detail: ".solid | .none" },
      { key: "cutout", kind: "scalar", detail: ".none | .petal | .circles | .circle | .corner-arc | .arc" }
    ],
    fishtail: [
      { key: "base", kind: "scalar", detail: ".preset-or-named-fishtail" },
      { key: "shape", kind: "scalar", detail: ".plain | .concave | .convex | .crown | .vase | .flower | .flower-concave" },
      { key: "high", kind: "scalar", detail: "highest point ratio of banxin.width (<= 3.0)" },
      { key: "low", kind: "scalar", detail: "lowest point ratio of banxin.width (0 = split)" },
      { key: "mid", kind: "scalar", detail: "middle point (crown/vase/flower/flower-concave)" },
      { key: "fill", kind: "scalar", detail: ".solid | .none" },
      { key: "cutout", kind: "scalar", detail: ".none | .petal | .circles | .circle | .corner-arc | .arc" },
      { key: "topline", kind: "scalar", detail: "true | false" },
      { key: "bottomline", kind: "scalar", detail: "true | false" },
      { key: "gap", kind: "scalar", detail: "both line gaps (multiple of dividerstroke or length)" },
      { key: "topgap", kind: "scalar", detail: "top contour line gap" },
      { key: "bottomgap", kind: "scalar", detail: "bottom straight line gap" },
      { key: "topcircle", kind: "block", detail: "top hollow circle [radius, height]" }
    ],
    "fishtail>topcircle": [
      { key: "radius", kind: "scalar", detail: "circle radius (ratio of banxin.width or length)" },
      { key: "height", kind: "scalar", detail: "height above top edge/contour (ratio or length)" }
    ],
    "banxin>slot": [
      { key: "text", kind: "scalar", detail: "braced text/meta template" },
      { key: "valign", kind: "scalar", detail: ".top | .center | .bottom" },
      { key: "spacing", kind: "scalar", detail: ".em | .bounds | .metrics" },
      { key: "step", kind: "scalar", detail: "character step" }
    ],
    titlepage: [
      { key: "font", kind: "scalar", detail: "default title font" },
      { key: "ratios", kind: "scalar", detail: "column ratios (e.g. [1, 2.5, 1])" },
      { key: "dividers", kind: "scalar", detail: ".all | .none | ..." },
      { key: "topbox", kind: "block", detail: "topbox style" },
      { key: "col", kind: "indexed", detail: "col[1][...]", snippet: "col[${1:1}][${2}]" }
    ],
    "titlepage>topbox": [
      { key: "bottommargin", kind: "scalar", detail: "margin below topbox" },
      { key: "padding", kind: "scalar", detail: "inner padding" },
      { key: "size", kind: "scalar", detail: "font size (pt)" },
      { key: "step", kind: "scalar", detail: "character step" }
    ],
    "titlepage>col": [
      { key: "font", kind: "scalar", detail: "font alias" },
      { key: "spacing", kind: "scalar", detail: ".em | .bounds | .metrics" },
      { key: "step", kind: "scalar", detail: "character step" },
      { key: "valign", kind: "scalar", detail: ".top | .center | .bottom" },
      { key: "top", kind: "scalar", detail: "top offset" },
      { key: "size", kind: "scalar", detail: "font size (pt)" }
    ],
    meipi: [
      { key: "colratio", kind: "scalar", detail: "column width ratio (default 2.5)" },
      { key: "font", kind: "scalar", detail: "font alias" },
      { key: "size", kind: "scalar", detail: "font size (pt)" },
      { key: "color", kind: "scalar", detail: ".red | .black | rgb[...] | cmyk[...]" },
      { key: "rows", kind: "scalar", detail: "max rows per column (default 6)" },
      { key: "gap", kind: "scalar", detail: "gap between meipi notes (default 0pt)" },
      { key: "sep", kind: "scalar", detail: "distance above frame top (default 6pt)" },
      { key: "linewidth", kind: "scalar", detail: "leader line width (default 0.8pt)" },
      { key: "overflow", kind: "scalar", detail: ".shift | .stack | .error" }
    ],
    sidetext: [
      { key: "rowratio", kind: "scalar", detail: "gloss column width ratio (default 2.5)" },
      { key: "font", kind: "scalar", detail: "font alias" },
      { key: "size", kind: "scalar", detail: "gloss font size (pt)" },
      { key: "color", kind: "scalar", detail: ".black | .red | .blue | rgb[...] | cmyk[...]" },
      { key: "rightx", kind: "scalar", detail: "right-side imaginary axis (default 0.86)" },
      { key: "leftx", kind: "scalar", detail: "left-side imaginary axis (default 0.14)" },
      { key: "align", kind: "scalar", detail: ".center | .top | .bottom" },
      { key: "overflow", kind: "scalar", detail: ".overhang | .stretch" }
    ],
    sidenote: [
      { key: "rowratio", kind: "scalar", detail: "note column width ratio (default 2.5)" },
      { key: "font", kind: "scalar", detail: "font alias" },
      { key: "size", kind: "scalar", detail: "note font size (pt)" },
      { key: "color", kind: "scalar", detail: ".red | .black | .blue | rgb[...] | cmyk[...]" },
      { key: "rightx", kind: "scalar", detail: "horizontal axis ratio (default 1)" },
      { key: "paddingtop", kind: "scalar", detail: "top frame clearance (default 4pt)" },
      { key: "paddingbottom", kind: "scalar", detail: "bottom frame clearance (default 4pt)" },
      { key: "collision", kind: "scalar", detail: ".warn | .overlap | .shift" }
    ],
    attributions: [
      { key: "valign", kind: "scalar", detail: ".bottom (default top)" },
      { key: "top", kind: "scalar", detail: "top margin (char rows)" },
      { key: "bottom", kind: "scalar", detail: "bottom margin (char rows)" },
      { key: "gap", kind: "scalar", detail: "row gap between parts (default 0)" }
    ],
    section: [
      { key: "heading", kind: "scalar", detail: "braced heading template" },
      { key: "break", kind: "scalar", detail: ".column | .page | .folio" },
      { key: "resetleaf", kind: "scalar", detail: "true | false" },
      { key: "repeatopening", kind: "scalar", detail: ".none | .juan" }
    ],
    subsection: [
      { key: "heading", kind: "scalar", detail: "braced heading template" },
      { key: "break", kind: "scalar", detail: ".column | .page | .folio" },
      { key: "resetleaf", kind: "scalar", detail: "true | false" }
    ],
    profile: [
      { key: "layout", kind: "scalar", detail: ".layout-name" },
      { key: "layout", label: "layout[...]", kind: "block", detail: "inline layout override" },
      { key: "banxin", kind: "scalar", detail: ".banxin-name" },
      { key: "banxin", label: "banxin[...]", kind: "block", detail: "inline banxin override" },
      { key: "section", kind: "scalar", detail: ".section-name" },
      { key: "section", label: "section[...]", kind: "block", detail: "inline section override" },
      { key: "subsection", kind: "scalar", detail: ".subsection-name" },
      { key: "subsection", label: "subsection[...]", kind: "block", detail: "inline subsection override" }
    ],
    parlayout: [
      { key: "top", kind: "scalar", detail: "top indent (cells)" },
      { key: "bottom", kind: "scalar", detail: "bottom indent (cells)" },
      { key: "first-indent", kind: "scalar", detail: "first-column indent (cells)" },
      { key: "valign", kind: "scalar", detail: ".top | .bottom" },
      { key: "hanging-add", kind: "scalar", detail: "hanging indent delta" }
    ],
    juan: [
      { key: "short", kind: "scalar", detail: "short label {\u2026}" },
      { key: "layout", kind: "scalar", detail: ".layout-name" }
    ],
    image: [
      { key: "path", kind: "scalar", detail: "{path/to/image.svg}" },
      { key: "cols", kind: "scalar", detail: "column span" },
      { key: "rows", kind: "scalar", detail: "row span" },
      { key: "valign", kind: "scalar", detail: ".top | .center | .bottom" }
    ],
    "font-global": [
      { key: "opticalcorrection", kind: "scalar", detail: "true | false (default false)" },
      { key: "substitutions", kind: "block", detail: "shared glyph substitutions {src}: {dst}" }
    ],
    font: [
      { key: "installed", kind: "scalar", detail: "{Font Name}" },
      { key: "file", kind: "scalar", detail: "{path/to/font}" },
      { key: "face", kind: "scalar", detail: "collection face index (default 0)" },
      { key: "opticalcorrection", kind: "scalar", detail: "true | false" },
      { key: "verticalbounds", kind: "block", detail: "per-glyph bounds" }
    ]
  };
  var VALUE_ENUMS = {
    format: [".folio", ".page"],
    leaffmt: [".full", ".shorthand"],
    "text>punctuation:display": ["true", "false"],
    "layout:dividers": ["true", "false"],
    "titlepage:dividers": [".all", ".none"],
    borderfromreserverows: ["true", "false"],
    opticalcorrection: ["true", "false"],
    resetleaf: ["true", "false"],
    reserverowplacement: [".inside", ".outside"],
    rulecolor: [".black", ".red", "rgb[${1:0}, ${2:0}, ${3:0}]", "cmyk[${1:0}, ${2:0}, ${3:0}, ${4:0}]"],
    borderstyle: [".all", ".sides", ".single"],
    tail: [".none", ".flower", ".flower-solid", ".flower-white", ".black", ".white"],
    "banxin>part>tail:top": [".none", ".flower", ".flower-solid", ".flower-white", ".black", ".white"],
    "banxin>part>tail:bottom": [".none", ".flower", ".flower-solid", ".flower-white", ".black", ".white"],
    "fishtail:shape": [".plain", ".concave", ".convex", ".crown", ".vase", ".flower", ".flower-concave"],
    "banxin>part>tail:shape": [".plain", ".concave", ".convex", ".crown", ".vase", ".flower", ".flower-concave"],
    "fishtail:fill": [".solid", ".none"],
    "banxin>part>tail:fill": [".solid", ".none"],
    "fishtail:cutout": [".none", ".petal", ".circles", ".circle", ".corner-arc", ".arc"],
    "banxin>part>tail:cutout": [".none", ".petal", ".circles", ".circle", ".corner-arc", ".arc"],
    "fishtail:topline": ["true", "false"],
    "fishtail:bottomline": ["true", "false"],
    "fishtail:topcircle": ["true", "false"],
    xiangbi: [".none", ".thin", ".thick"],
    "banxin>part>xiangbi:style": [".none", ".thin", ".thick"],
    "banxin>part>xiangbi:width": [".banxin.width", ".geometry.outerstroke"],
    "parlayout:valign": [".top", ".bottom"],
    "banxin>slot:valign": [".top", ".center", ".bottom"],
    "titlepage>col:valign": [".top", ".center", ".bottom"],
    "image:valign": [".top", ".center", ".bottom"],
    "attributions:valign": [".bottom"],
    "meipi:color": [".red", ".black", "rgb[${1:0}, ${2:0}, ${3:0}]", "cmyk[${1:0}, ${2:0}, ${3:0}, ${4:0}]"],
    "meipi:overflow": [".shift", ".stack", ".error"],
    "sidetext:color": [".black", ".red", ".blue", "rgb[${1:0}, ${2:0}, ${3:0}]", "cmyk[${1:0}, ${2:0}, ${3:0}, ${4:0}]"],
    "sidetext:align": [".center", ".top", ".bottom"],
    "sidetext:overflow": [".overhang", ".stretch"],
    "sidenote:color": [".red", ".black", ".blue", "rgb[${1:0}, ${2:0}, ${3:0}]", "cmyk[${1:0}, ${2:0}, ${3:0}, ${4:0}]"],
    "sidenote:collision": [".warn", ".overlap", ".shift"],
    spacing: [".em", ".bounds", ".metrics"],
    break: [".column", ".page", ".folio"],
    repeatopening: [".none", ".juan"]
  };
  function getValueEnums(schemaKey, key) {
    return VALUE_ENUMS[`${schemaKey}:${key}`] ?? VALUE_ENUMS[key] ?? null;
  }
  var ANNOTATION_OPTIONS = (() => {
    const seen = /* @__PURE__ */ new Set();
    const list = [];
    for (const [alias, canonical] of Object.entries(ANNOTATION_TYPE_ALIASES)) {
      if (seen.has(alias)) continue;
      seen.add(alias);
      list.push({
        label: alias,
        type: "enum",
        detail: alias === canonical ? "annotation style" : `\u2192 ${canonical}`
      });
    }
    for (const [tone, corner] of Object.entries(TONE_CORNER_ALIASES)) {
      if (seen.has(tone)) continue;
      seen.add(tone);
      list.push({
        label: tone,
        type: "enum",
        detail: `tone circle (${corner})`
      });
    }
    return list;
  })();
  function scanDocumentReferences(sources) {
    const list = Array.isArray(sources) ? sources : [sources];
    const refs = {
      font: /* @__PURE__ */ new Set(["ouyang", "fangsong"]),
      layout: /* @__PURE__ */ new Set(),
      banxin: /* @__PURE__ */ new Set(),
      parlayout: /* @__PURE__ */ new Set(),
      section: /* @__PURE__ */ new Set(),
      subsection: /* @__PURE__ */ new Set(),
      profile: /* @__PURE__ */ new Set(),
      metadata: /* @__PURE__ */ new Set(["juan", "leaf", "section", "subsection", "section-full", "subsection-full"])
    };
    for (const docText of list) {
      if (typeof docText !== "string" || !docText) continue;
      for (const m of docText.matchAll(/\\setup\s*\[\s*(font|layout|banxin|parlayout|section|subsection|profile)\s*\]\s*\[\s*([\p{L}_][\p{L}\p{N}_-]*)\s*\]\s*\[/gu)) {
        refs[m[1]].add(m[2]);
      }
      const metaMatch = docText.match(/\\setup\s*\[\s*metadata\s*\]\s*\[([\s\S]*?)\]/u);
      if (metaMatch) {
        for (const m of metaMatch[1].matchAll(/(?:^|[,\n])\s*([\p{L}_][\p{L}\p{N}_-]*)\s*:/gu)) {
          refs.metadata.add(m[1]);
        }
      }
    }
    return refs;
  }
  function analyzeCursorContext(beforeCursor) {
    const stack = [];
    let inComment = false;
    let pendingCommand = null;
    let pendingBlockName = "";
    let setupBracketCount = 0;
    let setupTarget = null;
    let expectingCommandArgs = null;
    let lastIndexedBlock = null;
    for (let i = 0; i < beforeCursor.length; i++) {
      const ch = beforeCursor[i];
      if (inComment) {
        if (ch === "\n") inComment = false;
        continue;
      }
      if (ch === "\\" && !ESCAPABLE.has(beforeCursor[i + 1])) {
        const rest = beforeCursor.slice(i + 1);
        const m = rest.match(/^[A-Za-z]+/u);
        if (m) {
          pendingCommand = m[0];
          expectingCommandArgs = pendingCommand;
          setupBracketCount = 0;
          setupTarget = null;
          pendingBlockName = "";
          i += m[0].length;
        }
        continue;
      }
      if (ch === "\\") {
        i++;
        continue;
      }
      if (ch === "%") {
        inComment = true;
        continue;
      }
      if (ch === "[") {
        let name = pendingBlockName.trim();
        let kind = "block";
        if (expectingCommandArgs === "setup") {
          if (setupBracketCount === 0) {
            kind = "setup-target";
            name = "setup-target";
          } else if (setupBracketCount === 1) {
            kind = "setup-arg2";
            name = setupTarget ?? "setup";
          } else {
            kind = "setup-body";
            name = setupTarget ?? "setup";
          }
          setupBracketCount++;
          expectingCommandArgs = null;
        } else if (expectingCommandArgs) {
          kind = "command";
          name = expectingCommandArgs;
          expectingCommandArgs = null;
        } else if (!name && lastIndexedBlock) {
          name = lastIndexedBlock;
        }
        lastIndexedBlock = null;
        const parentSquare = stack[stack.length - 1];
        if (parentSquare?.type === "square" && kind === "block" && name) {
          parentSquare.usedKeys.add(name);
        }
        stack.push({
          type: "square",
          kind,
          name,
          usedKeys: /* @__PURE__ */ new Set(),
          segmentStart: i + 1,
          colonKey: null
        });
        pendingBlockName = "";
        continue;
      }
      if (ch === "]") {
        const popped = stack.pop();
        if (popped?.kind === "setup-target") {
          setupTarget = beforeCursor.slice(popped.segmentStart, i).trim();
          expectingCommandArgs = "setup";
        } else if (popped?.kind === "setup-arg2") {
          expectingCommandArgs = "setup";
        } else {
          expectingCommandArgs = null;
        }
        lastIndexedBlock = popped?.name === "part" || popped?.name === "col" ? popped.name : null;
        pendingBlockName = "";
        continue;
      }
      if (ch === "{") {
        stack.push({
          type: "brace",
          name: expectingCommandArgs ?? pendingBlockName.trim(),
          segmentStart: i + 1
        });
        expectingCommandArgs = null;
        pendingBlockName = "";
        continue;
      }
      if (ch === "}") {
        stack.pop();
        pendingBlockName = "";
        continue;
      }
      const top = stack[stack.length - 1];
      if (top?.type === "square") {
        if (top.name === "m") {
          if (ch === "+") {
            top.segmentStart = i + 1;
          }
          continue;
        }
        if (ch === "," || ch === "\n") {
          top.colonKey = null;
          top.segmentStart = i + 1;
          pendingBlockName = "";
          continue;
        }
        if (ch === ":" && !top.colonKey) {
          const key = beforeCursor.slice(top.segmentStart, i).trim().replace(/^.*[,\n]/s, "").trim();
          if (/^[\p{L}_][\p{L}\p{N}_.-]*$/u.test(key)) {
            top.usedKeys.add(key);
            top.colonKey = key;
          }
          pendingBlockName = "";
          continue;
        }
        if (!top.colonKey && /[\p{L}\p{N}_-]/u.test(ch)) {
          pendingBlockName += ch;
          lastIndexedBlock = null;
        } else if (!top.colonKey && !/\s/u.test(ch)) {
          pendingBlockName = "";
          lastIndexedBlock = null;
        }
      } else if (!/\s/u.test(ch)) {
        expectingCommandArgs = null;
        lastIndexedBlock = null;
      }
    }
    return { stack };
  }
  function resolveTextSubSchema(last, prev) {
    if (last === "text") return "text";
    if (last === "full" && prev === "text") return "text>full";
    if (last === "half" && prev === "text") return "text>half";
    if (last === "punctuation" && (prev === "full" || prev === "half" || prev === "text")) return "text>punctuation";
    if (last === "annotation" && (prev === "full" || prev === "half" || prev === "text")) return "text>annotation";
    if ((last === "normal" || last === "small") && (prev === "full" || prev === "half")) return "text>variant";
    return null;
  }
  function resolveSchemaKey(stack) {
    const squares = stack.filter((s) => s.type === "square").map((s) => s.name);
    if (!squares.length) return null;
    const last = squares[squares.length - 1];
    const prev = squares[squares.length - 2];
    if (last === "setup-target") return "setup-target";
    if (last === "m") return "m";
    if (last === "hcol") return "hcol";
    if (last === "meta") return "meta";
    if (last === "useprofile") return "useprofile";
    if (last === "parlayout") return "parlayout";
    if (last === "juan") return "juan";
    if (last === "image") return "image";
    if (squares[0] === "geometry") {
      if (squares.length === 1) return "geometry";
      if (last === "frame") return "geometry>frame";
    }
    if (squares[0] === "layout" || squares[0] === "profile" && squares.includes("layout")) {
      if (last === "layout") return "layout";
      if (last === "grid") return "layout>grid";
      const textSchema2 = resolveTextSubSchema(last, prev);
      if (textSchema2) return textSchema2;
    }
    const textSchema = resolveTextSubSchema(last, prev);
    if (textSchema) return textSchema;
    if (squares[0] === "fishtail") {
      if (last === "topcircle") return "fishtail>topcircle";
      return "fishtail";
    }
    if (squares[0] === "banxin" || squares[0] === "profile" && squares.includes("banxin")) {
      if (last === "banxin") return "banxin";
      if (last === "text") return "banxin>text";
      if (last === "part" || /^\d+$/u.test(last) && prev === "part") return "banxin>part";
      if (last === "tail") return "banxin>part>tail";
      if ((last === "top" || last === "bottom") && prev === "tail") return "fishtail";
      if (last === "topcircle") return "fishtail>topcircle";
      if (last === "xiangbi") return "banxin>part>xiangbi";
      if ((last === "full" || last === "both" || last === "left" || last === "right") && (prev === "part" || /^\d+$/u.test(prev))) {
        return "banxin>slot";
      }
    }
    if (squares[0] === "titlepage") {
      if (squares.length === 1) return "titlepage";
      if (last === "topbox") return "titlepage>topbox";
      if (last === "col" || /^\d+$/u.test(last) && prev === "col") return "titlepage>col";
    }
    if (squares[0] === "section" || squares[0] === "profile" && last === "section") return "section";
    if (squares[0] === "subsection" || squares[0] === "profile" && last === "subsection") return "subsection";
    if (squares[0] === "profile") return "profile";
    if (squares[0] === "meipi") return "meipi";
    if (squares[0] === "sidetext") return "sidetext";
    if (squares[0] === "sidenote") return "sidenote";
    if (squares[0] === "font") {
      const topSquare = [...stack].reverse().find((s) => s.type === "square");
      if (topSquare?.kind === "setup-body") return "font";
      if (topSquare?.kind === "setup-arg2") return "font-global";
      return "font";
    }
    return null;
  }
  function expandSnippetTemplate(template) {
    let out = "";
    let firstOffset = null;
    let firstLength = 0;
    const placeholderRe = /\$\{(\d+)(?::([^}]*))?\}/gu;
    let lastIndex = 0;
    for (const match of template.matchAll(placeholderRe)) {
      out += template.slice(lastIndex, match.index);
      const defaultText = match[2] ?? "";
      if (firstOffset === null) {
        firstOffset = out.length;
        firstLength = defaultText.length;
      }
      out += defaultText;
      lastIndex = match.index + match[0].length;
    }
    out += template.slice(lastIndex);
    return {
      insertText: out,
      selectionOffset: firstOffset === null ? out.length : firstOffset,
      selectionLength: firstLength
    };
  }
  function makePlainItem(label, kind, detail = "", insertText = label) {
    return {
      label,
      kind,
      detail: detail ?? "",
      insertText,
      selectionOffset: insertText.length,
      selectionLength: 0
    };
  }
  function makeSnippetItem(label, kind, detail, template) {
    const expanded = expandSnippetTemplate(template);
    return {
      label,
      kind,
      detail: detail ?? "",
      insertText: expanded.insertText,
      selectionOffset: expanded.selectionOffset,
      selectionLength: expanded.selectionLength
    };
  }
  var RAW_COMMAND_ITEMS = Object.entries(commands_default).filter(([, spec]) => !spec.setupTarget).map(([name, spec]) => {
    const snippet = COMMAND_SNIPPETS[name];
    return snippet ? makeSnippetItem(`\\${name}`, "keyword", spec.type, snippet) : makePlainItem(`\\${name}`, "keyword", spec.type, `\\${name}`);
  });
  function buildNativeKeyItem(entry) {
    const label = entry.label ?? entry.key;
    if (entry.snippet) {
      return makeSnippetItem(label, "property", entry.detail, entry.snippet);
    }
    if (entry.kind === "block") {
      return makeSnippetItem(label, "property", entry.detail, `${entry.key}[\${1}]`);
    }
    return makePlainItem(label, "property", entry.detail, `${entry.key}:`);
  }
  function buildNativeValueItems(key, schemaKey, refs) {
    if (key === "font") {
      return [...refs.font].map((name) => makePlainItem(`.${name}`, "variable", "font"));
    }
    if (key === "layout" || key === "banxin" || key === "section" || key === "subsection") {
      return [...refs[key]].map((name) => makePlainItem(`.${name}`, "variable", key));
    }
    const enums = getValueEnums(schemaKey, key);
    if (!enums) return [];
    return enums.map(
      (v) => v.includes("${") ? makeSnippetItem(`${v.split("[")[0]}[...]`, "function", "", v) : makePlainItem(v, "enum", "")
    );
  }
  function matchBefore(before, pos, regex) {
    const flags = regex.flags.includes("u") ? regex.flags : `${regex.flags}u`;
    const anchored = new RegExp(`(?:${regex.source})$`, flags);
    const m = anchored.exec(before);
    if (!m) return null;
    return { from: pos - m[0].length, to: pos, text: m[0] };
  }
  function filterAndRankItems(items, query) {
    const q = String(query ?? "").toLowerCase();
    if (!q) return items;
    const prefixMatches = [];
    const substringMatches = [];
    for (const item of items) {
      const labelLower = item.label.toLowerCase();
      if (labelLower.startsWith(q)) {
        prefixMatches.push(item);
      } else if (labelLower.includes(q)) {
        substringMatches.push(item);
      }
    }
    return [...prefixMatches, ...substringMatches];
  }
  var IMAGE_EXTENSIONS = /* @__PURE__ */ new Set(["svg", "png", "jpg", "jpeg", "webp", "gif", "tiff", "tif", "bmp", "heic"]);
  function getCtexCompletions(docText, pos, options = {}) {
    const text = String(docText ?? "");
    const safePos = Math.max(0, Math.min(text.length, Number(pos) || 0));
    const explicit = Boolean(options.explicit);
    const extraSources = Array.isArray(options.extraSources) ? options.extraSources : [];
    const projectFiles = Array.isArray(options.projectFiles) ? options.projectFiles : [];
    const before = text.slice(0, safePos);
    const finalize = (from, rawItems) => {
      const typed = text.slice(from, safePos);
      const items = filterAndRankItems(rawItems, typed);
      if (!items.length) return null;
      return { from, to: safePos, items };
    };
    const cmdMatch = matchBefore(before, safePos, /\\[A-Za-z]*/u);
    if (cmdMatch) {
      return finalize(cmdMatch.from, RAW_COMMAND_ITEMS);
    }
    const { stack } = analyzeCursorContext(before);
    const top = stack[stack.length - 1];
    if (!top) return null;
    if (top.type === "brace" && (top.name === "begin" || top.name === "end")) {
      const word2 = matchBefore(before, safePos, /[\p{L}_][\p{L}\p{N}_-]*/u);
      if (!word2 && !explicit) return null;
      const envs = ["document", "titlepage", "juanopening", "attributions"].map(
        (env) => makePlainItem(env, "keyword", "environment")
      );
      return finalize(word2 ? word2.from : safePos, envs);
    }
    if (top.type === "brace" && (top.name === "input" || top.name === "include")) {
      const pathMatch = matchBefore(before, safePos, /[^}\n]*/u);
      const from = top.segmentStart;
      if (!pathMatch?.text && !explicit && !projectFiles.length) return null;
      const ctexFiles = projectFiles.filter((p) => typeof p === "string" && p.toLowerCase().endsWith(".ctex")).map((p) => makePlainItem(p, "file", top.name === "input" ? "preamble file" : "body file"));
      return finalize(from, ctexFiles);
    }
    if (top.type === "brace") {
      const parentSquare = stack[stack.length - 2];
      if (parentSquare?.type === "square" && parentSquare.name === "image" && parentSquare.colonKey === "path") {
        const from = top.segmentStart;
        const imageFiles = projectFiles.filter((p) => {
          if (typeof p !== "string") return false;
          const dot = p.lastIndexOf(".");
          return dot !== -1 && IMAGE_EXTENSIONS.has(p.slice(dot + 1).toLowerCase());
        }).map((p) => makePlainItem(p, "file", "image asset"));
        return finalize(from, imageFiles);
      }
      return null;
    }
    if (top.type !== "square") return null;
    const schemaKey = resolveSchemaKey(stack);
    const refs = scanDocumentReferences([text, ...extraSources]);
    if (schemaKey === "setup-target") {
      const word2 = matchBefore(before, safePos, /[A-Za-z]*/u);
      if (!word2?.text && !explicit) return null;
      return finalize(
        word2 ? word2.from : safePos,
        SETUP_TARGETS2.map((t2) => makePlainItem(t2, "keyword", "setup target"))
      );
    }
    if (schemaKey === "m") {
      const seg = before.slice(top.segmentStart);
      if (seg.includes(",")) {
        const firstRaw = seg.split(",")[0].trim().toLowerCase();
        const firstType = TONE_CORNER_ALIASES[firstRaw] ? "outlined-circle" : normalizeAnnotationType(firstRaw);
        const word3 = matchBefore(before, safePos, /\.[A-Za-z]*/u);
        if (!word3 && !explicit) return null;
        const colorOpts = [
          makePlainItem(".red", "enum", "#7c1823"),
          makePlainItem(".black", "enum", "#000000"),
          makePlainItem(".blue", "enum", "#1a4b8c"),
          makePlainItem(".green", "enum", "#1f6f43"),
          makePlainItem(".amber", "enum", "#b45309"),
          makePlainItem(".purple", "enum", "#6d28d9"),
          makePlainItem(".gray", "enum", "#57534e")
        ];
        const modifierOpts = isContinuousLineAnnotation(firstType) ? [
          makePlainItem(".l", "enum", "left side of column"),
          makePlainItem(".r", "enum", "right side of column"),
          makePlainItem(".left", "enum", "left side (alias)"),
          makePlainItem(".right", "enum", "right side (alias)")
        ] : isPointMarkAnnotation(firstType) ? [
          makePlainItem(".l", "enum", "left side of column"),
          makePlainItem(".r", "enum", "right side of column"),
          makePlainItem(".left", "enum", "left side (alias)"),
          makePlainItem(".right", "enum", "right side (alias)"),
          makePlainItem(".c", "enum", "centered on character (\u6B63\u62B9)"),
          makePlainItem(".center", "enum", "centered (alias)"),
          makePlainItem(".bl", "enum", "bottom-left corner (\u5E73\u8072)"),
          makePlainItem(".tl", "enum", "top-left corner (\u4E0A\u8072)"),
          makePlainItem(".tr", "enum", "top-right corner (\u53BB\u8072)"),
          makePlainItem(".br", "enum", "bottom-right corner (\u5165\u8072)"),
          makePlainItem(".ping", "enum", "bottom-left (\u5E73\u8072)"),
          makePlainItem(".shang", "enum", "top-left (\u4E0A\u8072)"),
          makePlainItem(".qu", "enum", "top-right (\u53BB\u8072)"),
          makePlainItem(".ru", "enum", "bottom-right (\u5165\u8072)")
        ] : [];
        return finalize(word3 ? word3.from : safePos, [...modifierOpts, ...colorOpts]);
      }
      const word2 = matchBefore(before, safePos, /[A-Za-z-]*/u);
      if (!word2?.text && !explicit) return null;
      return finalize(
        word2 ? word2.from : safePos,
        ANNOTATION_OPTIONS.map((opt) => makePlainItem(opt.label, opt.type, opt.detail))
      );
    }
    if (schemaKey === "hcol") {
      const word2 = matchBefore(before, safePos, /\.?[\p{L}_][\p{L}\p{N}_-]*/u);
      const dotOnly = !word2 ? matchBefore(before, safePos, /\./u) : null;
      if (!word2 && !dotOnly && !explicit) return null;
      return finalize(
        word2 ? word2.from : dotOnly ? dotOnly.from : safePos,
        [".left", ".right", ".l", ".r"].map((label) => makePlainItem(label, "enum", "half-column side"))
      );
    }
    if (schemaKey === "meta") {
      const word2 = matchBefore(before, safePos, /\.?[\p{L}\p{N}_-]*/u);
      if (!word2?.text && !explicit) return null;
      return finalize(
        word2 ? word2.from : safePos,
        [...refs.metadata].map((name) => makePlainItem(`.${name}`, "variable", "metadata"))
      );
    }
    if (schemaKey === "useprofile") {
      const word2 = matchBefore(before, safePos, /\.?[\p{L}\p{N}_-]*/u);
      if (!word2?.text && !explicit) return null;
      return finalize(
        word2 ? word2.from : safePos,
        [...refs.profile].map((name) => makePlainItem(`.${name}`, "variable", "profile"))
      );
    }
    if (top.colonKey) {
      const word2 = matchBefore(before, safePos, /\.?[\p{L}\p{N}_-]*/u);
      let effectiveSchema = schemaKey;
      let effectiveKey = top.colonKey;
      if (top.colonKey.includes(".")) {
        const segments = top.colonKey.split(".");
        effectiveKey = segments.pop();
        const syntheticStack = [
          ...stack,
          ...segments.map((seg) => ({ type: "square", kind: "block", name: seg }))
        ];
        effectiveSchema = resolveSchemaKey(syntheticStack) ?? schemaKey;
      }
      const valueItems = buildNativeValueItems(effectiveKey, effectiveSchema, refs);
      if (!valueItems.length || !word2?.text && !explicit) return null;
      return finalize(word2 ? word2.from : safePos, valueItems);
    }
    const dottedPrefix = matchBefore(before, safePos, /(?:[\p{L}_][\p{L}\p{N}_-]*\.)+[\p{L}\p{N}_-]*/u);
    if (dottedPrefix) {
      const segs = dottedPrefix.text.split(".");
      const typedLeaf = segs.pop() ?? "";
      const syntheticStack = [
        ...stack,
        ...segs.map((seg) => ({ type: "square", kind: "block", name: seg }))
      ];
      const subSchema = resolveSchemaKey(syntheticStack);
      const subEntries = subSchema ? BLOCK_SCHEMAS[subSchema] : null;
      if (subEntries?.length) {
        return finalize(safePos - typedLeaf.length, subEntries.map(buildNativeKeyItem));
      }
    }
    const entries = BLOCK_SCHEMAS[schemaKey];
    if (!entries) return null;
    const remaining = entries.filter((e) => e.kind === "indexed" || !top.usedKeys.has(e.key));
    if (schemaKey === "parlayout" && top.kind === "command" && top.usedKeys.size === 0) {
      const seg = before.slice(top.segmentStart);
      if (!/[,\n]/u.test(seg)) {
        const refWord = matchBefore(before, safePos, /\.[\p{L}\p{N}_-]*/u);
        const presetItems = [
          makePlainItem(".default", "keyword", "reset to default"),
          ...[...refs.parlayout].map((name) => makePlainItem(`.${name}`, "variable", "parlayout preset"))
        ];
        if (refWord) {
          return finalize(refWord.from, presetItems);
        }
        const keyWord = matchBefore(before, safePos, /[\p{L}\p{N}_-]*/u);
        if (!keyWord?.text && !explicit) return null;
        return finalize(keyWord ? keyWord.from : safePos, [...presetItems, ...remaining.map(buildNativeKeyItem)]);
      }
    }
    const word = matchBefore(before, safePos, /[\p{L}\p{N}_-]*/u);
    if (!word?.text && !explicit) return null;
    if (!remaining.length) return null;
    return finalize(word ? word.from : safePos, remaining.map(buildNativeKeyItem));
  }

  // web/js/editor/hover_core.js
  var HOVER_ENUM_OPTIONS = /* @__PURE__ */ new Set([
    ...Object.values(VALUE_ENUMS).flat().filter((value) => /^\.[^.]+$/u.test(value) && ![".song", ".kai", ".fangsong", ".ouyang"].includes(value)),
    ".dense",
    ".loose",
    ".single",
    ".double",
    ".simple",
    ".outside",
    ".inside",
    ".r",
    ".l"
  ]);
  function fenceCtex(code) {
    return "```ctex\n" + code + "\n```";
  }
  function formatSchemaFields(schemaKey, nested = {}, indent = "", separator = "\n") {
    const entries = BLOCK_SCHEMAS[schemaKey] ?? [];
    const seen = /* @__PURE__ */ new Set();
    const parts = [];
    for (const entry of entries) {
      if (seen.has(entry.key)) continue;
      seen.add(entry.key);
      if (entry.kind === "block" && nested[entry.key]) {
        const inner = formatSchemaFields(nested[entry.key], {}, indent + "  ", "\n");
        parts.push(`${indent}${entry.key}[
${inner}
${indent}]`);
      } else if (entry.kind === "block") {
        parts.push(`${indent}${entry.key}[...]`);
      } else if (entry.kind === "indexed") {
        parts.push(`${indent}${entry.detail}`);
      } else {
        const enums = getValueEnums(schemaKey, entry.key);
        const val = enums ? enums.map((v) => v.split("[")[0]).join("|") : "";
        parts.push(`${indent}${entry.key}:${val}`);
      }
    }
    return parts.join(separator);
  }
  var COMMAND_DOCS = {
    setup: {
      syntax: "\\setup[target][...]\n\\setup[target][name][...]",
      body: [
        "Targets: font, geometry, layout, metadata, banxin, fishtail, titlepage, meipi, sidetext, sidenote, section, subsection, profile",
        "Named targets: font, layout, section, subsection, banxin, fishtail, parlayout, meipi, sidetext, sidenote, profile"
      ].join("\n")
    },
    "setup:geometry": {
      syntax: "\\setup[geometry][...]",
      body: fenceCtex(formatSchemaFields("geometry", { frame: "geometry>frame" }))
    },
    "setup:layout": {
      syntax: "\\setup[layout][...]\n\\setup[layout][name][...]",
      body: fenceCtex([
        formatSchemaFields("layout", { grid: "layout>grid" }).replace(/\ntext\[\.\.\.\]$/u, ""),
        "text[",
        "  font:.name",
        `  punctuation[${formatSchemaFields("text>punctuation", {}, "", ", ")}]`,
        `  annotation[${formatSchemaFields("text>annotation", {}, "", ", ")}]`,
        "  full[font:, punctuation[...], annotation[...], normal[font:, size:], small[font:, size:]]",
        "  half[font:, punctuation[...], annotation[...], normal[font:, size:], small[font:, size:]]",
        "]"
      ].join("\n"))
    },
    "setup:fishtail": {
      syntax: "\\setup[fishtail][name[...];]\n\\setup[fishtail][name][...]",
      description: [
        "Defines reusable parametric banxin fishtail styles referenced via tail:.name or tail[top:.name; bottom:.name;].",
        formatSchemaFields("fishtail", { topcircle: "fishtail>topcircle" })
      ].join("\n")
    },
    "setup:banxin": {
      syntax: "\\setup[banxin][...]\n\\setup[banxin][name][...]",
      body: fenceCtex([
        formatSchemaFields("banxin", { text: "banxin>text" }).replace(/\npart\[1\]\[\.\.\.\];$/u, ""),
        "part[1..5][",
        formatSchemaFields("banxin>part", {}, "  "),
        `  slot[${formatSchemaFields("banxin>slot", {}, "", " ")}];`,
        "];"
      ].join("\n"))
    },
    "setup:titlepage": {
      syntax: "\\setup[titlepage][...]",
      body: fenceCtex([
        formatSchemaFields("titlepage", { topbox: "titlepage>topbox" }).replace(/\ncol\[1\]\[\.\.\.\];$/u, ""),
        "col[1..4][",
        formatSchemaFields("titlepage>col", {}, "  "),
        "];"
      ].join("\n"))
    },
    "setup:meipi": {
      syntax: "\\setup[meipi][...]\n\\setup[meipi][name][...]",
      body: fenceCtex(formatSchemaFields("meipi"))
    },
    meipi: {
      syntax: "\\meipi[preset; leader: true|false; mark: .oc; label: {\u7532}; color: .red; rows: 6; gap: 4pt; size: 7pt; font: .alias]{...}",
      body: "Upper-margin commentary (\u7709\u6279) anchored to the preceding character."
    },
    "setup:sidetext": {
      syntax: "\\setup[sidetext][...]\n\\setup[sidetext][name][...]",
      body: fenceCtex(formatSchemaFields("sidetext"))
    },
    sidetext: {
      syntax: "\\sidetext[preset; {text}; right/r: {...}; left/l: {...}; align: .center|.top|.bottom; overflow: .overhang|.stretch; rowratio: 2.5; rightx: 0.86; leftx: 0.14; size: 7.5pt; color: .red; font: .alias]{base}",
      body: "Per-character or per-phrase inline side gloss (\u65C1\u6CE8) rendered next to `{base}`."
    },
    "setup:sidenote": {
      syntax: "\\setup[sidenote][...]\n\\setup[sidenote][name][...]",
      body: fenceCtex(formatSchemaFields("sidenote"))
    },
    sidenote: {
      syntax: "\\sidenote[preset; rightx: 1; paddingtop: 4pt; paddingbottom: 4pt; rowratio: 2.5; collision: .warn|.overlap|.shift; size: 7.5pt; color: .red; font: .alias]{commentary}",
      body: "Marginal commentary (\u5074\u6279) anchored to the preceding character, flowing downward along the column side."
    },
    "setup:section": {
      syntax: "\\setup[section][...]\n\\setup[section][name][...]",
      body: fenceCtex(formatSchemaFields("section"))
    },
    "setup:subsection": {
      syntax: "\\setup[subsection][...]\n\\setup[subsection][name][...]",
      body: fenceCtex(formatSchemaFields("subsection"))
    },
    "setup:profile": {
      syntax: "\\setup[profile][name][...]",
      body: fenceCtex([
        "layout:.name | layout[...]",
        "banxin:.name | banxin[...]",
        "section:.name | section[...]",
        "subsection:.name | subsection[...]"
      ].join("\n"))
    },
    "setup:font": {
      syntax: "\\setup[font][alias][...]\n\\setup[font][...]",
      body: fenceCtex([
        `\\setup[font][alias][
${formatSchemaFields("font", {}, "  ")}
]`,
        `\\setup[font][
${formatSchemaFields("font-global", {}, "  ")}
]`
      ].join("\n"))
    },
    "setup:metadata": {
      syntax: "\\setup[metadata][...]",
      body: "Define fields with `key:{value}` (referenced via `\\meta[.key]`)."
    },
    "setup:parlayout": {
      syntax: "\\setup[parlayout][name][...]",
      body: fenceCtex(`\\setup[parlayout][clause][
${formatSchemaFields("parlayout", {}, "  ")}
]`)
    },
    parlayout: {
      syntax: `\\parlayout[.default | .name, ${formatSchemaFields("parlayout", {}, "", ", ")}]`,
      body: "Paragraph indentation & vertical alignment (between paragraphs). Use `.default` to reset or `.name` to apply a named `\\setup[parlayout][name][...]` preset."
    },
    m: {
      syntax: "\\m[style, where, color]{...} or \\m[spec1 + spec2 + ...]{...}",
      body: [
        "Side marks: oc, fc, os, fs, fe, be, ot, ft, od, fd, osq, fsq, hfl, hfr, hc/hcl/hcr (.l/.r stack vertically; .c centered \u6B63\u62B9)",
        "Tone marks: ping (.bl \u5E73), shang (.tl \u4E0A), qu (.tr \u53BB), ru (.br \u5165); hc auto-orients c / inverted c",
        "Line marks: sl, wl, dl, dsl, dtl (default .l); ob, fb (default .r)",
        "Boxes:      ox, fx, orx, frx, ocx, fcx, ocir, fcir",
        "Colors:     .red, .black, .blue, .green, .amber, .purple, .gray, #hex, rgb[...], cmyk[...]"
      ].join("\n")
    },
    dcol: {
      syntax: "\\dcol{...} or \\dcol[.flow]{...}",
      body: "Half-width double-column commentary."
    },
    lcol: {
      syntax: "\\lcol{...}",
      body: "Half-width single-column commentary anchored to the left sub-column."
    },
    rcol: {
      syntax: "\\rcol{...}",
      body: "Half-width single-column commentary anchored to the right sub-column."
    },
    hcol: {
      syntax: "\\hcol[.left|.right|.l|.r]{...}",
      body: "Alias for \\lcol{...} / \\rcol{...} (half-width single-column commentary)."
    },
    attributions: {
      syntax: "\\begin{attributions}[valign:.bottom, top:0, bottom:0, gap:0] ... \\end{attributions}",
      body: "Multi-column attribution block (1\u201310 parts per \\entry[...]); supports valign:.bottom and top/bottom char-row margins like \\parlayout, centers shared parts (cutting dividers on even spans), and stretches shorter parts to match the longest string."
    },
    entry: {
      syntax: "\\entry[{Part 1}, {Part 2}, ...]",
      body: "One attribution column inside \\begin{attributions} (1 to 10 braced parts; supports \\dcol, \\lcol, \\rcol)."
    },
    small: {
      syntax: "\\small{...}",
      body: "Small-variant text size within the active full/half kind."
    },
    sm: {
      syntax: "\\sm{...}",
      body: "Shorthand for `\\small{...}`."
    },
    text: {
      syntax: "\\text[font:.name, full[...], half[...]]",
      body: "Scoped typography & punctuation/annotation ratio overrides."
    },
    juan: {
      syntax: "\\juan[short:{...}, layout:.name]{Full Title}",
      body: "Starts a new juan (folio break + leaf reset)."
    },
    section: {
      syntax: "\\section[short:{...}]{Full Title}",
      body: "Section heading using active `\\setup[section]` template."
    },
    subsection: {
      syntax: "\\subsection[short:{...}]{Full Title}",
      body: "Subsection heading using active `\\setup[subsection]` template."
    },
    useprofile: {
      syntax: "\\useprofile[.name]",
      body: "Switches active presentation profile for subsequent headings."
    },
    meta: {
      syntax: "\\meta[.key]",
      body: "Inserts metadata value (e.g. `.juan`, `.leaf`, `.section`, `.subsection`, or custom key)."
    },
    begin: {
      syntax: "\\begin{document | titlepage | juanopening}",
      body: "Opens a document environment."
    },
    end: {
      syntax: "\\end{document | titlepage | juanopening}",
      body: "Closes a document environment."
    },
    image: {
      syntax: "\\image[path:{...}, ...]",
      body: "Embeds a column-aligned image asset."
    },
    input: {
      syntax: "\\input{path.ctex}",
      body: "Includes preamble setup definitions from another file."
    },
    include: {
      syntax: "\\include{path.ctex}",
      body: "Includes body content from another file."
    },
    tai: {
      syntax: "\\tai{...}",
      body: "Honorific raised-column text."
    },
    nuotai: {
      syntax: "\\nuotai",
      body: "Honorific inline space (\u632A\u62AC)."
    },
    pushup: {
      syntax: "\\pushup[n]",
      body: "Raises paragraph start by n cells."
    },
    newpage: { syntax: "\\newpage", body: "Forces a page break." },
    newfolio: { syntax: "\\newfolio", body: "Forces a folio break." },
    lastcol: { syntax: "\\lastcol", body: "Advances to the last column." },
    newline: { syntax: "\\newline", body: "Breaks to the next column/line." }
  };
  function getCommandHoverInfo(docText, pos) {
    let start = pos;
    while (start > 0 && /[A-Za-z]/u.test(docText[start - 1])) start--;
    if (start === 0 || docText[start - 1] !== "\\") return null;
    const from = start - 1;
    let end = pos;
    while (end < docText.length && /[A-Za-z]/u.test(docText[end])) end++;
    const name = docText.slice(start, end);
    if (!name || !commands_default[name]) return null;
    let doc = COMMAND_DOCS[name];
    if (name === "setup") {
      const targetMatch = docText.slice(end).match(/^\s*\[\s*([a-z]+)\s*\]/u);
      if (targetMatch && COMMAND_DOCS[`setup:${targetMatch[1]}`]) {
        doc = COMMAND_DOCS[`setup:${targetMatch[1]}`];
      }
    }
    return {
      from,
      to: end,
      name,
      type: commands_default[name].type,
      syntax: doc?.syntax ?? `\\${name}`,
      body: doc?.body ?? ""
    };
  }
  function safeParseDocument(docText) {
    try {
      return parseTextCommandDocument(docText);
    } catch {
      return null;
    }
  }
  function escapeRegExp(text) {
    return text.replace(/[.*+?^${}()|[\]\\]/gu, "\\$&");
  }
  function isInsideSetupBlock(docText, pos) {
    const before = docText.slice(0, pos);
    const setupIndex = before.lastIndexOf("\\setup");
    if (setupIndex === -1) return false;
    let i = setupIndex + 6;
    let blocksSeen = 0;
    while (i < pos) {
      while (i < pos && /\s/u.test(docText[i])) i++;
      if (i >= pos || docText[i] !== "[") break;
      let depth = 0;
      while (i < pos) {
        if (docText[i] === "[") depth++;
        else if (docText[i] === "]") {
          depth--;
          if (depth === 0) {
            i++;
            break;
          }
        }
        i++;
      }
      if (depth > 0) return true;
      blocksSeen++;
      if (blocksSeen >= 3) return false;
    }
    return false;
  }
  function scanHierarchyMetadataBefore(docText, pos) {
    const prefix = docText.slice(0, pos);
    const state = {
      juan: "",
      "juan-full": "",
      section: "",
      "section-full": "",
      subsection: "",
      "subsection-full": ""
    };
    const headingRe = /\\(juan|section|subsection)(?:\[([^\]]*)\])?\{([^}]*)\}/gu;
    for (const match of prefix.matchAll(headingRe)) {
      const [, kind, opts, fullName] = match;
      const shortMatch = opts?.match(/\bshort\s*:\s*\{([^}]*)\}/u);
      const abbr = shortMatch ? shortMatch[1] : fullName;
      if (kind === "juan") {
        state.juan = abbr;
        state["juan-full"] = fullName;
        state.section = "";
        state["section-full"] = "";
        state.subsection = "";
        state["subsection-full"] = "";
      } else if (kind === "section") {
        state.section = abbr;
        state["section-full"] = fullName;
        state.subsection = "";
        state["subsection-full"] = "";
      } else {
        state.subsection = abbr;
        state["subsection-full"] = fullName;
      }
    }
    return state;
  }
  function collectPagesFromLayout(layout) {
    const pages = [];
    for (const item of layout?.items ?? []) {
      if (item.type === "page" && item.pageModel) pages.push(item.pageModel);
      else {
        if (item.rightPage) pages.push(item.rightPage);
        if (item.leftPage) pages.push(item.leftPage);
      }
    }
    return pages;
  }
  function resolveDynamicMetadata(docText, doc, pos, key) {
    const inSetup = isInsideSetupBlock(docText, pos);
    let layout = null;
    if (doc) {
      try {
        const mode = doc.banxinSetup ? "folio" : doc.layoutSetup?.format ?? "page";
        layout = layoutDocument(doc, mode);
      } catch {
        layout = null;
      }
    }
    if (inSetup) {
      const pages = collectPagesFromLayout(layout);
      let sample = "";
      for (const page of pages) {
        sample = key === "leaf" ? page?.leafLabel ?? (page?.leafNumber != null ? String(page.leafNumber) : "") : page?.metadataContext?.[key] ?? "";
        if (sample) break;
      }
      if (!sample && key !== "leaf") {
        sample = scanHierarchyMetadataBefore(docText, docText.length)[key];
      }
      return sample ? `(dynamic, e.g. "${sample}")` : "(dynamic)";
    }
    const cursorLine = docText.slice(0, pos).split("\n").length;
    let matchedPage = null;
    for (const page of collectPagesFromLayout(layout)) {
      for (const seg of page.segments ?? []) {
        const line = seg.lineNumber ?? seg.origin?.lineNumber ?? 0;
        if (line > 0 && line <= cursorLine) matchedPage = page;
      }
    }
    if (matchedPage) {
      const layoutValue = key === "leaf" ? matchedPage.leafLabel ?? (matchedPage.leafNumber != null ? String(matchedPage.leafNumber) : "") : matchedPage.metadataContext?.[key];
      if (layoutValue) return layoutValue;
    }
    if (key !== "leaf") {
      const scanned = scanHierarchyMetadataBefore(docText, pos)[key];
      if (scanned) return scanned;
    }
    return "(dynamic)";
  }
  function detectNamedSetupTarget(docText, start) {
    const prefix = docText.slice(Math.max(0, start - 60), start);
    if (/\\useprofile\s*\[\s*$/u.test(prefix)) return "profile";
    if (/\\banxin\s*\[\s*$/u.test(prefix) || /\bbanxin\s*:\s*$/u.test(prefix)) return "banxin";
    if (/\\layout\s*\[\s*$/u.test(prefix) || /\blayout\s*:\s*$/u.test(prefix)) return "layout";
    if (/\bsection\s*:\s*$/u.test(prefix)) return "section";
    if (/\bsubsection\s*:\s*$/u.test(prefix)) return "subsection";
    if (/\b(?:font|full-font|half-font)\s*:\s*$/u.test(prefix)) return "font";
    if (/\bstyle\s*:\s*$/u.test(prefix)) {
      const before = docText.slice(0, start);
      const lastSec = before.lastIndexOf("\\section");
      const lastSub = before.lastIndexOf("\\subsection");
      return lastSub > lastSec ? "subsection" : "section";
    }
    return null;
  }
  function readBalancedBracketBlock(text, openIndex) {
    let depth = 0;
    for (let i = openIndex; i < text.length; i++) {
      const ch = text[i];
      if (ch === "\\") {
        i++;
        continue;
      }
      if (ch === "[") depth++;
      else if (ch === "]") {
        depth--;
        if (depth === 0) return text.slice(openIndex + 1, i).trim();
      }
    }
    return null;
  }
  function dedentBlock(text) {
    const lines = text.split("\n");
    const indents = lines.slice(1).filter((line) => line.trim().length > 0).map((line) => line.match(/^[ \t]*/u)[0].length);
    const minIndent = indents.length ? Math.min(...indents) : 0;
    if (!minIndent) return text.trim();
    return [lines[0].trimEnd(), ...lines.slice(1).map((line) => line.slice(minIndent))].join("\n").trim();
  }
  function extractNamedSetupBody(sources, target, name) {
    const pattern = new RegExp(
      `\\\\setup\\s*\\[\\s*${escapeRegExp(target)}\\s*\\]\\s*\\[\\s*${escapeRegExp(name)}\\s*\\]\\s*\\[`,
      "u"
    );
    for (const src of sources) {
      if (typeof src !== "string") continue;
      const match = pattern.exec(src);
      if (match) {
        const openIndex = match.index + match[0].length - 1;
        const body = readBalancedBracketBlock(src, openIndex);
        if (body !== null) return dedentBlock(body);
      }
    }
    return null;
  }
  function resolveUnitRefBase(docText, doc, refName) {
    const ctx = createLayoutContext(doc?.geometry ?? {});
    if (refName === "banxin.width") {
      let value = doc?.banxinSetup?.width ?? null;
      if (value == null) {
        const banxinMatch = docText.match(/\\setup\s*\[\s*banxin\s*\]\s*\[([\s\S]*?)\n\]/u);
        const widthMatch = banxinMatch?.[1]?.match(/\bwidth\s*:\s*(\d+(?:\.\d+)?|\.\d+)\s*(pt|mm|cm|px)/u);
        if (widthMatch) value = Number(widthMatch[1]) * UNIT_TO_PT[widthMatch[2]];
      }
      return value;
    }
    if (refName === "geometry.width") return ctx.frame.width ?? null;
    if (refName === "geometry.height") return ctx.frame.height ?? null;
    if (refName === "geometry.outerstroke") {
      if (doc?.geometry?.frame?.outerStrokeWidth != null) return ctx.frame.outerStrokeWidth;
      const m = docText.match(/\bouterstroke\s*:\s*(\d+(?:\.\d+)?|\.\d+)\s*(pt|mm|cm|px)/u);
      return m ? Number(m[1]) * UNIT_TO_PT[m[2]] : ctx.frame.outerStrokeWidth;
    }
    if (refName === "geometry.dividerstroke") return ctx.frame.dividerStrokeWidth;
    if (refName === "geometry.simplestroke") return ctx.frame.simpleStrokeWidth;
    if (refName === "text.full.size") return doc?.fontSetup?.full?.size ?? ctx.token.fullCjkFontSize;
    if (refName === "text.half.size") return doc?.fontSetup?.half?.size ?? ctx.token.halfCjkFontSize;
    if (refName === "text.normal.size") return doc?.fontSetup?.normal?.size ?? ctx.token.fullCjkFontSize;
    if (refName === "text.small.size") return doc?.fontSetup?.small?.size ?? ctx.token.fullSmallCjkFontSize;
    return null;
  }
  function resolveReferencedVariableValue(docText, token, start, extraSources = []) {
    const doc = safeParseDocument(docText);
    const refName = token.slice(1);
    if (SUPPORTED_UNIT_REFS.has(refName)) {
      return { kind: "unit", value: resolveUnitRefBase(docText, doc, refName), doc };
    }
    const metaPrefix = docText.slice(Math.max(0, start - 20), start);
    if (/\\meta\s*\[\s*$/u.test(metaPrefix)) {
      const key = token.slice(1);
      let value = doc?.metadata?.[key];
      if (value == null) {
        const metaBlock = docText.match(/\\setup\s*\[\s*metadata\s*\]\s*\[([\s\S]*?)\]/u);
        const entryMatch = metaBlock?.[1]?.match(new RegExp(`\\b${escapeRegExp(key)}\\s*:\\s*\\{([^}]*)\\}`, "u"));
        if (entryMatch) value = entryMatch[1];
      }
      return { kind: "meta", key, value, doc };
    }
    const target = detectNamedSetupTarget(docText, start);
    if (target && !token.slice(1).includes(".")) {
      const name = token.slice(1);
      const body = extractNamedSetupBody([docText, ...extraSources], target, name);
      if (body !== null) {
        return { kind: "named-setup", target, name, body };
      }
      if (target === "font" && ["song", "kai", "fangsong", "ouyang"].includes(name)) {
        return { kind: "named-setup", target, name, body: "(built-in font)", isCode: false };
      }
      if (target === "profile" && name === "default") {
        return { kind: "named-setup", target, name, body: "(default document profile)", isCode: false };
      }
      return { kind: "named-setup", target, name, body: "(not found in loaded files)", isCode: false };
    }
    return null;
  }
  function getVariableHoverInfo(docText, pos, extraSources = []) {
    let start = pos;
    while (start > 0 && /[\p{L}\p{N}_.-]/u.test(docText[start - 1])) start--;
    let end = pos;
    while (end < docText.length && /[\p{L}\p{N}_.-]/u.test(docText[end])) end++;
    const token = docText.slice(start, end);
    if (!/^\.[\p{L}_][\p{L}\p{N}_-]*(?:\.[\p{L}_][\p{L}\p{N}_-]*)*$/u.test(token)) return null;
    const resolved = resolveReferencedVariableValue(docText, token, start, extraSources);
    if (!resolved) return null;
    if (resolved.kind === "named-setup") {
      const body = resolved.isCode === false ? resolved.body : fenceCtex(resolved.body || "(empty)");
      return {
        from: start,
        to: end,
        kind: "named-setup",
        syntax: `\\setup[${resolved.target}][${resolved.name}]`,
        body
      };
    }
    if (resolved.kind === "unit") {
      const { value } = resolved;
      const linePrefix = docText.slice(docText.lastIndexOf("\n", start - 1) + 1, start);
      const factorMatch = linePrefix.match(/(?:^|[:\s])(\d+(?:\.\d+)?|\.\d+)\s*$/u);
      let body = `Current value: \`${formatLengthPt(value)}\``;
      if (factorMatch && value != null) {
        const factor = Number(factorMatch[1]);
        body += `
\`${factor} \xD7 ${formatLengthPt(value)} = ${formatLengthPt(factor * value)}\``;
      }
      return { from: start, to: end, kind: "unit", syntax: token, body };
    }
    const dynamicKeys = /* @__PURE__ */ new Set(["leaf", "juan", "juan-full", "section", "section-full", "subsection", "subsection-full"]);
    const display = dynamicKeys.has(resolved.key) ? resolveDynamicMetadata(docText, resolved.doc, start, resolved.key) : resolved.value || "(empty)";
    return {
      from: start,
      to: end,
      kind: "meta",
      syntax: `\\meta[${token}]`,
      body: `Current value: ${display}`
    };
  }
  function getCtexHoverInfo(docText, pos, extraSources = []) {
    const text = String(docText ?? "");
    const safePos = Math.max(0, Math.min(text.length, Number(pos) || 0));
    const sources = Array.isArray(extraSources) ? extraSources : [];
    const cmdInfo = getCommandHoverInfo(text, safePos);
    if (cmdInfo) {
      return {
        from: cmdInfo.from,
        to: cmdInfo.to,
        kind: cmdInfo.type || "command",
        syntax: cmdInfo.syntax,
        body: cmdInfo.body
      };
    }
    const varInfo = getVariableHoverInfo(text, safePos, sources);
    if (varInfo) {
      return {
        from: varInfo.from,
        to: varInfo.to,
        kind: varInfo.kind || "variable",
        syntax: varInfo.syntax,
        body: varInfo.body
      };
    }
    return null;
  }

  // scripts/woodblock-engine-entry.js
  var PAGE_TEMPLATE_CACHE = /* @__PURE__ */ new Map();
  var PAGE_TEMPLATE_CACHE_MAX = 300;
  function hashString64(str) {
    let h1 = 2166136261;
    let h2 = 2654435769;
    for (let i = 0; i < str.length; i += 1) {
      const ch = str.charCodeAt(i);
      h1 ^= ch;
      h1 = Math.imul(h1, 16777619);
      h2 ^= ch + (i & 255);
      h2 = Math.imul(h2, 2246822507);
    }
    return `${(h1 >>> 0).toString(36)}_${(h2 >>> 0).toString(36)}`;
  }
  function hashVisualLayoutItem(item, contextHashCache) {
    let h1 = 2166136261;
    let h2 = 2654435769;
    const mixInt = (n) => {
      const v = n | 0;
      h1 ^= v;
      h1 = Math.imul(h1, 16777619);
      h2 ^= v + 2654435769;
      h2 = Math.imul(h2, 2246822507);
    };
    const mixNum = (x) => {
      mixInt(Number.isFinite(x) ? Math.round(x * 1e3) : 2147483647);
    };
    const mixStr = (s) => {
      if (!s) {
        mixInt(0);
        return;
      }
      mixInt(s.length);
      for (let i = 0; i < s.length; i += 1) {
        const ch = s.charCodeAt(i);
        h1 ^= ch;
        h1 = Math.imul(h1, 16777619);
        h2 ^= ch + (i & 255);
        h2 = Math.imul(h2, 2246822507);
      }
    };
    const mixContext = (ctx) => {
      if (!ctx) {
        mixInt(0);
        return;
      }
      let cached = contextHashCache.get(ctx);
      if (cached === void 0) {
        cached = hashString64(JSON.stringify(ctx));
        contextHashCache.set(ctx, cached);
      }
      mixStr(cached);
    };
    const mixBorderColumns = (cols) => {
      if (!cols || !cols.length) {
        mixInt(0);
        return;
      }
      mixInt(cols.length);
      for (let i = 0; i < cols.length; i += 1) {
        const c = cols[i];
        mixNum(c.x ?? 0);
        mixNum(c.top ?? 0);
        mixNum(c.width ?? 0);
        mixNum(c.height ?? 0);
        mixInt(c.majorColumn ?? -1);
      }
    };
    const mixAnnotation = (a) => {
      mixStr(a.type);
      if (a.side) mixStr(a.side);
      if (a.color) mixStr(a.color);
      if (a.label) mixStr(a.label);
      if (a.center) mixInt(31);
      if (a.corner) mixStr(a.corner);
    };
    const hashPageModel = (m) => {
      if (!m) {
        mixInt(0);
        return;
      }
      mixInt(11);
      mixNum(m.width ?? 0);
      mixNum(m.height ?? 0);
      mixContext(m.context);
      if (m.titleLayout) {
        mixInt(12);
        mixStr(JSON.stringify(m.titleLayout));
      }
      if (m.borderColumns?.length) {
        mixInt(13);
        mixBorderColumns(m.borderColumns);
      }
      if (m.meipiItems?.length) {
        mixInt(14);
        mixStr(JSON.stringify(m.meipiItems));
      }
      if (m.sidetextItems?.length) {
        mixInt(15);
        mixStr(JSON.stringify(m.sidetextItems));
      }
      if (m.sidenoteItems?.length) {
        mixInt(16);
        mixStr(JSON.stringify(m.sidenoteItems));
      }
      const segs = m.segments;
      if (segs) {
        mixInt(segs.length);
        for (let si = 0; si < segs.length; si += 1) {
          const s = segs[si];
          mixInt(s.startMajorColumn ?? -1);
          mixInt(s.firstMajorColumnTopRow ?? -1);
          mixInt(s.defaultTopRow ?? -1);
          if (s.attributions) {
            mixInt(21);
            for (let ai = 0; ai < s.attributions.length; ai += 1) {
              const a = s.attributions[ai];
              mixStr(a.character);
              mixNum(a.x);
              mixNum(a.y);
              mixStr(a.kind);
            }
            continue;
          }
          if (s.image) {
            const img = s.image;
            mixInt(22);
            mixNum(img.left);
            mixNum(img.top);
            mixNum(img.width);
            mixNum(img.height);
            mixStr(img.markup);
            continue;
          }
          const placements = s.placements;
          if (placements) {
            mixInt(placements.length);
            for (let pi = 0; pi < placements.length; pi += 1) {
              const p = placements[pi];
              mixInt(p.kind === "full" ? 1 : 2);
              mixInt(p.majorColumn ?? -1);
              mixInt(p.column ?? -1);
              mixInt(p.row ?? -1);
              const tok = p.token;
              if (tok) {
                mixStr(tok.content);
                if (tok.sizeVariant && tok.sizeVariant !== "normal") mixStr(tok.sizeVariant);
                const tm = tok.trailingMarks;
                if (tm && tm.length > 0) {
                  mixInt(tm.length);
                  for (let ti = 0; ti < tm.length; ti += 1) mixStr(tm[ti]);
                }
                if (tok.annotations && tok.annotations.length > 0) {
                  mixInt(tok.annotations.length);
                  for (let ai = 0; ai < tok.annotations.length; ai += 1) mixAnnotation(tok.annotations[ai]);
                } else if (tok.annotation) {
                  mixInt(1);
                  mixAnnotation(tok.annotation);
                }
                if (tok.textStyle) {
                  let tsHash = contextHashCache.get(tok.textStyle);
                  if (tsHash === void 0) {
                    tsHash = hashString64(JSON.stringify(tok.textStyle));
                    contextHashCache.set(tok.textStyle, tsHash);
                  }
                  mixStr(tsHash);
                }
              }
            }
          }
        }
      }
    };
    mixStr(item.type);
    mixNum(item.width ?? 0);
    mixNum(item.height ?? 0);
    mixNum(item.gapWidth ?? 0);
    mixNum(item.leftPageWidth ?? 0);
    mixNum(item.rightPageWidth ?? 0);
    mixContext(item.context);
    if (item.banxin) mixStr(JSON.stringify(item.banxin));
    if (item.borderColumns?.length) mixBorderColumns(item.borderColumns);
    if (item.type === "page") {
      hashPageModel(item.pageModel);
    } else if (item.type === "title-folio") {
      hashPageModel(item.rightPage);
    } else {
      hashPageModel(item.rightPage);
      hashPageModel(item.leftPage);
    }
    return `${(h1 >>> 0).toString(36)}_${(h2 >>> 0).toString(36)}`;
  }
  function extractPageSyncSignature(item) {
    const parts = [];
    const visitModel = (m) => {
      if (!m) return;
      if (m.segments) {
        for (const s of m.segments) {
          const line = s.segment?.origin?.line ?? s.segment?.lineNumber ?? "";
          const file = s.segment?.origin?.file ?? "";
          const para = s.segment?.paragraphId ?? "";
          const len = s.placements?.length ?? s.attributions?.length ?? (s.image ? 1 : 0);
          parts.push(`${file}:${line}:${para}:${len}`);
        }
      }
      for (const notes of [m.notes, m.meipi, m.headerNotes]) {
        if (!notes) continue;
        for (const n of notes) {
          parts.push(`n:${n.lineNumber ?? ""}:${n.glyphs?.length ?? 0}`);
        }
      }
    };
    if (item.type === "page") visitModel(item.pageModel);
    else if (item.type === "title-folio") visitModel(item.rightPage);
    else {
      visitModel(item.rightPage);
      visitModel(item.leftPage);
    }
    return parts.join("|");
  }
  function putPageTemplateCache(key, value) {
    if (PAGE_TEMPLATE_CACHE.size >= PAGE_TEMPLATE_CACHE_MAX) {
      const oldest = PAGE_TEMPLATE_CACHE.keys().next().value;
      if (oldest !== void 0) PAGE_TEMPLATE_CACHE.delete(oldest);
    }
    PAGE_TEMPLATE_CACHE.set(key, value);
  }
  if (typeof globalThis.TextEncoder === "undefined") {
    globalThis.TextEncoder = class TextEncoder {
      encode(str) {
        const s = String(str ?? "");
        const out = [];
        for (let i = 0; i < s.length; i += 1) {
          let cp = s.charCodeAt(i);
          if (cp >= 55296 && cp <= 56319 && i + 1 < s.length) {
            const low = s.charCodeAt(i + 1);
            if (low >= 56320 && low <= 57343) {
              cp = 65536 + (cp - 55296 << 10) + (low - 56320);
              i += 1;
            }
          }
          if (cp < 128) {
            out.push(cp);
          } else if (cp < 2048) {
            out.push(192 | cp >> 6, 128 | cp & 63);
          } else if (cp < 65536) {
            out.push(224 | cp >> 12, 128 | cp >> 6 & 63, 128 | cp & 63);
          } else {
            out.push(
              240 | cp >> 18,
              128 | cp >> 12 & 63,
              128 | cp >> 6 & 63,
              128 | cp & 63
            );
          }
        }
        return new Uint8Array(out);
      }
    };
  }
  if (typeof globalThis.structuredClone === "undefined") {
    globalThis.structuredClone = (value) => value === void 0 ? void 0 : JSON.parse(JSON.stringify(value));
  }
  function parseSvgImageAsset(svgText) {
    const svgMatch = String(svgText).match(/<svg\b([^>]*)>/iu);
    if (!svgMatch) throw new Error("Not a valid SVG file.");
    const attrs = svgMatch[1];
    let viewBox = null;
    const vbMatch = attrs.match(/\bviewBox\s*=\s*["']([^"']+)["']/iu);
    if (vbMatch) {
      const nums = vbMatch[1].trim().split(/[\s,]+/u).map(Number);
      if (nums.length === 4 && nums.every(Number.isFinite) && nums[2] > 0 && nums[3] > 0) {
        viewBox = nums;
      }
    }
    if (!viewBox) {
      const w = Number(attrs.match(/\bwidth\s*=\s*["']\s*([0-9.]+)/iu)?.[1] ?? 0);
      const h = Number(attrs.match(/\bheight\s*=\s*["']\s*([0-9.]+)/iu)?.[1] ?? 0);
      if (Number.isFinite(w) && Number.isFinite(h) && w > 0 && h > 0) {
        viewBox = [0, 0, w, h];
      }
    }
    if (!viewBox) throw new Error("SVG is missing a valid viewBox or width/height.");
    const start = svgMatch.index + svgMatch[0].length;
    const end = svgText.lastIndexOf("</svg>");
    const markup = end > start ? svgText.slice(start, end) : svgText;
    return { viewBox, markup };
  }
  function makeFileLoader(host, activePath, activeText, hasProjectRoot, loadedFiles = null) {
    if (loadedFiles) {
      loadedFiles.set(String(activePath).replaceAll("\\", "/"), String(activeText ?? ""));
    }
    return async (relPath) => {
      const normalized = String(relPath).replaceAll("\\", "/");
      if (normalized === activePath) return activeText;
      if (!hasProjectRoot) {
        throw new Error(`Included file "${normalized}" could not be loaded without a project folder.`);
      }
      const result = host.readFile(normalized);
      if (!result || !result.ok) {
        throw new Error(result?.error || `Included file "${normalized}" was not found.`);
      }
      const content = String(result.content ?? "");
      if (loadedFiles) {
        loadedFiles.set(normalized, content);
      }
      return content;
    };
  }
  function buildLineStarts(text) {
    const starts = [0];
    for (let i = 0; i < text.length; i += 1) {
      const code = text.charCodeAt(i);
      if (code === 13) {
        if (text.charCodeAt(i + 1) === 10) i += 1;
        starts.push(i + 1);
      } else if (code === 10) {
        starts.push(i + 1);
      }
    }
    return starts;
  }
  function lineNumberForOffset(lineStarts, offset) {
    let lo = 0;
    let hi = lineStarts.length - 1;
    while (lo <= hi) {
      const mid = lo + hi >> 1;
      if (lineStarts[mid] <= offset) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return Math.max(1, hi + 1);
  }
  function formatCodePoint2(ch) {
    const cp = ch?.codePointAt?.(0);
    if (cp == null) return "";
    return `U+${cp.toString(16).toUpperCase().padStart(4, "0")}`;
  }
  function queryHostGlyphCoverage(scene, fontDefs, host) {
    const missingSetByFont = /* @__PURE__ */ new Map();
    const substitutedSetByFont = /* @__PURE__ */ new Map();
    let hasCoverageInfo = false;
    if (typeof host?.checkMissingGlyphs !== "function") {
      return { missingSetByFont, substitutedSetByFont, hasCoverageInfo };
    }
    const uniqueCharsByFont = /* @__PURE__ */ new Map();
    const collectTextChars = (nodes) => {
      for (const n of nodes ?? []) {
        if (n.type === "text" && typeof n.text === "string" && n.font) {
          let set = uniqueCharsByFont.get(n.font);
          if (!set) {
            set = /* @__PURE__ */ new Set();
            uniqueCharsByFont.set(n.font, set);
          }
          for (const ch of n.text) {
            set.add(ch);
          }
        }
        if (n.children?.length) {
          collectTextChars(n.children);
        }
      }
    };
    for (const p of scene?.pages ?? []) {
      collectTextChars(p.children);
    }
    if (uniqueCharsByFont.size === 0) {
      return { missingSetByFont, substitutedSetByFont, hasCoverageInfo };
    }
    const queryObj = {};
    for (const [fontAlias, charSet] of uniqueCharsByFont.entries()) {
      queryObj[fontAlias] = Array.from(charSet).join("");
    }
    try {
      const rawMissing = host.checkMissingGlyphs(JSON.stringify(queryObj), JSON.stringify(fontDefs));
      const parsedMissing = JSON.parse(rawMissing || "{}");
      for (const [fontAlias, entry] of Object.entries(parsedMissing)) {
        if (typeof entry === "string") {
          if (entry.length > 0) {
            missingSetByFont.set(fontAlias, new Set(Array.from(entry)));
          }
        } else if (entry && typeof entry === "object") {
          hasCoverageInfo = true;
          if (typeof entry.missing === "string" && entry.missing.length > 0) {
            missingSetByFont.set(fontAlias, new Set(Array.from(entry.missing)));
          }
          if (typeof entry.substituted === "string" && entry.substituted.length > 0) {
            substitutedSetByFont.set(fontAlias, new Set(Array.from(entry.substituted)));
          }
        }
      }
    } catch {
    }
    return { missingSetByFont, substitutedSetByFont, hasCoverageInfo };
  }
  function collectRawInspectorTemplatesByPage(scene, fontDefs, coverage) {
    const { missingSetByFont, substitutedSetByFont, hasCoverageInfo } = coverage;
    const subMapByFont = /* @__PURE__ */ new Map();
    for (const [fontName, fontDef] of Object.entries(fontDefs ?? {})) {
      const subMap = fontDef?.substitutions;
      if (subMap && typeof subMap === "object" && Object.keys(subMap).length > 0) {
        subMapByFont.set(fontName, subMap);
      }
    }
    const hasAnyMissing = [...missingSetByFont.values()].some((s) => s && s.size > 0);
    const builtRawInspectorByLocalPage = /* @__PURE__ */ new Map();
    if (!hasAnyMissing && subMapByFont.size === 0) {
      return builtRawInspectorByLocalPage;
    }
    const visitInspectorNodes = (nodes, localIdx) => {
      for (const node of nodes ?? []) {
        if (node.type === "text" && typeof node.text === "string" && node.text.length > 0 && node.font) {
          const missingSet = missingSetByFont.get(node.font);
          const substitutedSet = substitutedSetByFont.get(node.font);
          const subMap = subMapByFont.get(node.font);
          const needsMissing = Boolean(missingSet && missingSet.size > 0);
          const needsSubs = Boolean(subMap) && (!hasCoverageInfo || Boolean(substitutedSet && substitutedSet.size > 0));
          if (needsMissing || needsSubs) {
            const source = node.source ?? null;
            let bucket = builtRawInspectorByLocalPage.get(localIdx);
            if (!bucket) {
              bucket = [];
              builtRawInspectorByLocalPage.set(localIdx, bucket);
            }
            for (const ch of node.text) {
              if (needsMissing && missingSet.has(ch)) {
                bucket.push({
                  kind: "missing",
                  character: ch,
                  displayCharacter: "\u3007",
                  codePoint: formatCodePoint2(ch),
                  targetCodePoint: null,
                  font: node.font,
                  file: source?.file ?? null,
                  line: Number.isInteger(source?.line) ? source.line : null,
                  charIndex: Number.isInteger(source?.charIndex) ? source.charIndex : null,
                  noteKind: source?.noteKind ?? null,
                  noteIndex: Number.isInteger(source?.noteIndex) ? source.noteIndex : null,
                  side: source?.side ?? null
                });
              } else if (needsSubs && Object.hasOwn(subMap, ch) && (!hasCoverageInfo || substitutedSet.has(ch))) {
                const target = subMap[ch];
                if (target && target !== ch) {
                  bucket.push({
                    kind: "substitution",
                    character: ch,
                    displayCharacter: target,
                    codePoint: formatCodePoint2(ch),
                    targetCodePoint: formatCodePoint2(target),
                    font: node.font,
                    file: source?.file ?? null,
                    line: Number.isInteger(source?.line) ? source.line : null,
                    charIndex: Number.isInteger(source?.charIndex) ? source.charIndex : null,
                    noteKind: source?.noteKind ?? null,
                    noteIndex: Number.isInteger(source?.noteIndex) ? source.noteIndex : null,
                    side: source?.side ?? null
                  });
                }
              }
            }
          }
        }
        if (node.children?.length) {
          visitInspectorNodes(node.children, localIdx);
        }
      }
    };
    (scene?.pages ?? []).forEach((p, idx) => visitInspectorNodes(p.children, idx));
    return builtRawInspectorByLocalPage;
  }
  function createSourceSpanResolver(loadedFiles, activePath, activeText) {
    const splitLinesByFile = /* @__PURE__ */ new Map();
    const paragraphOffsetsCache = /* @__PURE__ */ new Map();
    return (file, line, charIndex, noteKind = null, noteIndex = null, side = null) => {
      if (!Number.isInteger(line) || line <= 0) return null;
      const fileKey = String(file || activePath).replaceAll("\\", "/");
      const fileText = loadedFiles.get(fileKey) ?? (fileKey === activePath ? activeText : null);
      if (typeof fileText !== "string") return null;
      const cacheKey = `${fileKey}:${line}`;
      let cached = paragraphOffsetsCache.get(cacheKey);
      if (!cached) {
        let preSplit = splitLinesByFile.get(fileKey);
        if (!preSplit) {
          preSplit = splitLinesWithOffsets(fileText);
          splitLinesByFile.set(fileKey, preSplit);
        }
        const spans = scanParagraphSourceSpans(fileText, line, preSplit);
        const metaEntry2 = spans.body.find((e) => e.isMeta) ?? null;
        cached = { ...spans, metaEntry: metaEntry2 };
        paragraphOffsetsCache.set(cacheKey, cached);
      }
      let entries;
      if (noteKind === "meipi" && Number.isInteger(noteIndex)) {
        entries = cached.meipi[noteIndex] ?? [];
      } else if (noteKind === "sidenote" && Number.isInteger(noteIndex)) {
        entries = cached.sidenote[noteIndex] ?? [];
      } else if (noteKind === "sidetext" && Number.isInteger(noteIndex) && (side === "right" || side === "left")) {
        entries = cached.sidetext[noteIndex]?.[side] ?? [];
      } else {
        entries = cached.body;
      }
      if (!entries.length) return null;
      const metaEntry = noteKind ? null : cached.metaEntry;
      const entry = Number.isInteger(charIndex) && charIndex >= 0 ? entries[charIndex] ?? metaEntry ?? entries[entries.length - 1] : metaEntry ?? entries[0];
      if (!entry || !Number.isFinite(entry.from) || !Number.isFinite(entry.to)) return null;
      return { fileKey, fileText, from: entry.from, to: entry.to };
    };
  }
  function enrichInspectorItemsWithSourceSpans(rawInspectorItems, resolveSourceSpan) {
    const lineStartsByFile = /* @__PURE__ */ new Map();
    return rawInspectorItems.map((item) => {
      let displayLine = item.line ?? null;
      const span = resolveSourceSpan(item.file, item.line, item.charIndex, item.noteKind, item.noteIndex, item.side);
      if (span) {
        let lineStarts = lineStartsByFile.get(span.fileKey);
        if (!lineStarts) {
          lineStarts = buildLineStarts(span.fileText);
          lineStartsByFile.set(span.fileKey, lineStarts);
        }
        displayLine = lineNumberForOffset(lineStarts, span.from);
      }
      return {
        ...item,
        displayLine,
        from: span?.from ?? null,
        to: span?.to ?? null
      };
    });
  }
  function render(payloadJson, host, onSuccess, onError) {
    let pdfPreview = false;
    let entryPath = "main.ctex";
    let activeSourceMap = null;
    Promise.resolve().then(async () => {
      const input = JSON.parse(payloadJson);
      const hasProjectRoot = Boolean(input.hasProjectRoot);
      entryPath = input.entryPath || "main.ctex";
      const activePath = input.activePath || "main.ctex";
      const activeText = input.activeText ?? "";
      const sceneOnly = Boolean(input.sceneOnly);
      pdfPreview = Boolean(input.pdfPreview);
      const debugOptions = input.debugOptions ?? null;
      const loadedFiles = /* @__PURE__ */ new Map();
      const loadFile = makeFileLoader(host, activePath, activeText, hasProjectRoot, loadedFiles);
      const prepared = await prepareProjectPreview({
        entryPath: hasProjectRoot ? entryPath : null,
        sourcePath: activePath,
        sourceText: activeText,
        loadFile
      });
      activeSourceMap = prepared.sourceMap ?? null;
      const documentModel = parseTextCommandDocument(
        prepared.sourceText ?? activeText,
        prepared.inheritedSetup ?? null,
        { sourceMap: activeSourceMap }
      );
      await resolveDocumentImages(documentModel, {
        sourcePath: prepared.previewPath ?? activePath,
        loadImage: async (relPath) => {
          const svgText = await loadFile(relPath);
          return { path: relPath, ...parseSvgImageAsset(svgText) };
        }
      });
      const { context, mode, borderFromReserveRows } = resolveLayoutContext(
        documentModel,
        null,
        "folio",
        createLayoutContext()
      );
      let fontBounds = null;
      const boundsQueries = collectBoundsSpacingQueries(documentModel, context);
      if (boundsQueries.length > 0 && typeof host.computeBounds === "function") {
        const boundsReplyJson = host.computeBounds(
          JSON.stringify(boundsQueries),
          JSON.stringify(documentModel.fontSetup ?? null)
        );
        if (boundsReplyJson) {
          const boundsReply = JSON.parse(boundsReplyJson);
          if (boundsReply?.fonts) {
            fontBounds = boundsReply.fonts;
          }
        }
      }
      const layoutModel = layoutDocument(documentModel, mode, {
        context,
        previewFile: prepared.previewFile ?? null,
        borderFromReserveRows,
        fontBounds
      });
      const knownPageKeys = pdfPreview && Array.isArray(input.knownPageKeys) ? new Set(input.knownPageKeys) : null;
      let pageKeys = null;
      let syncKeys = null;
      let dirtyPdfIndices = null;
      let onlyPageIndices = null;
      if (pdfPreview && !sceneOnly) {
        const globalVisualKey = hashString64(JSON.stringify({
          fontDefinitions: documentModel.fontSetup ?? {},
          debug: Boolean(debugOptions?.enabled),
          borderFromReserveRows: Boolean(borderFromReserveRows),
          geometry: documentModel.geometry ?? null,
          fontBounds: fontBounds ?? null
        }));
        const totalLayoutPages = layoutModel.items.length;
        pageKeys = new Array(totalLayoutPages);
        syncKeys = new Array(totalLayoutPages);
        dirtyPdfIndices = [];
        const buildSet = /* @__PURE__ */ new Set();
        const contextHashCache = /* @__PURE__ */ new Map();
        for (let i = 0; i < totalLayoutPages; i += 1) {
          const item = layoutModel.items[i];
          const pKey = `${globalVisualKey}:${hashVisualLayoutItem(item, contextHashCache)}`;
          const sKey = `${pKey}:${hashString64(extractPageSyncSignature(item))}`;
          pageKeys[i] = pKey;
          syncKeys[i] = sKey;
          const isPdfDirty = !knownPageKeys || !knownPageKeys.has(pKey);
          if (isPdfDirty) {
            dirtyPdfIndices.push(i);
            buildSet.add(i);
          } else if (!PAGE_TEMPLATE_CACHE.has(sKey)) {
            buildSet.add(i);
          }
        }
        onlyPageIndices = buildSet;
      }
      const scene = buildScene(layoutModel, {
        plainText: true,
        borderMode: true,
        debug: pdfPreview ? Boolean(debugOptions?.enabled) : false,
        borderFromReserveRows,
        displayOptions: {},
        geometry: documentModel.geometry ?? null,
        skipReadingOrder: Boolean(pdfPreview && !sceneOnly),
        onlyPageIndices
      });
      const deduplicateSceneSVGs = (targetScene) => {
        const defs = [];
        const indexByMarkup = /* @__PURE__ */ new Map();
        const visit = (nodes) => {
          for (const n of nodes ?? []) {
            if (n.type === "svg" && typeof n.markup === "string") {
              let idx = indexByMarkup.get(n.markup);
              if (idx === void 0) {
                idx = defs.length;
                defs.push(n.markup);
                indexByMarkup.set(n.markup, idx);
              }
              n.svgRef = idx;
              delete n.markup;
            }
            if (n.children?.length) {
              visit(n.children);
            }
          }
        };
        for (const p of targetScene.pages ?? []) {
          visit(p.children);
        }
        if (defs.length > 0) {
          targetScene.svgDefs = defs;
        }
      };
      if (sceneOnly) {
        deduplicateSceneSVGs(scene);
        onSuccess(JSON.stringify({ type: "result", scene, pages: [], fonts: [], inspectorItems: [] }));
        return;
      }
      const fontDefs = scene.fontDefinitions ?? {};
      const fonts = [];
      for (const [alias, def] of Object.entries(fontDefs)) {
        if (def?.installed) {
          fonts.push({
            alias,
            browserFamily: `ctex-font-${alias}`,
            installed: def.installed
          });
        }
      }
      const utf8Encoder = new TextEncoder();
      const glyphCoverage = queryHostGlyphCoverage(scene, fontDefs, host);
      const { missingSetByFont, substitutedSetByFont, hasCoverageInfo } = glyphCoverage;
      const resolveTextNode = (n) => {
        if (fontDefs[n.font]?.installed) {
          n.browserFamily = `ctex-font-${n.font}`;
        }
        if (n.scaleX == null) n.scaleX = 1;
        if (n.correction == null) n.correction = 0;
        const subMap = fontDefs[n.font]?.substitutions;
        const missingSet = n.font ? missingSetByFont.get(n.font) : null;
        const substitutedSet = n.font ? substitutedSetByFont.get(n.font) : null;
        if (typeof n.text === "string") {
          const needsSubs = Boolean(subMap && !n.substitutions?.length) && (!hasCoverageInfo || Boolean(substitutedSet && substitutedSet.size > 0));
          const needsMissing = Boolean(missingSet && !n.missingClusters?.length);
          if (needsSubs || needsMissing) {
            const subs = [];
            const missingClusters = [];
            let byteOffset = 0;
            for (const ch of n.text) {
              if (needsMissing && missingSet.has(ch)) {
                missingClusters.push(byteOffset);
              }
              if (needsSubs && (!hasCoverageInfo || substitutedSet.has(ch))) {
                const target = Object.hasOwn(subMap, ch) ? subMap[ch] : null;
                if (target) {
                  const fromCp = ch.codePointAt(0);
                  const toCp = target.codePointAt(0);
                  if (fromCp != null && toCp != null && fromCp !== toCp) {
                    subs.push({ cluster: byteOffset, from: fromCp, to: toCp });
                  }
                }
              }
              byteOffset += utf8Encoder.encode(ch).length;
            }
            if (subs.length) n.substitutions = subs;
            if (missingClusters.length) n.missingClusters = missingClusters;
          }
        }
        if (!Array.isArray(n.baseline)) {
          const size = Number.isFinite(n.size) ? n.size : 16;
          const sx = Number.isFinite(n.scaleX) ? n.scaleX : 1;
          const nx = Number.isFinite(n.x) ? n.x : 0;
          const ny = Number.isFinite(n.y) ? n.y : 0;
          if (n.placement === "baseline" || n.direction === "ttb") {
            n.baseline = [nx, ny];
          } else if (n.placement === "trailing") {
            n.baseline = [nx - size * sx, ny];
          } else {
            const chars = Array.from(String(n.text ?? "")).length || 1;
            const midRatio = n.baselineMode === "bounds-center" ? n.boundsMidRatio ?? 0.35 : 0.35;
            n.baseline = [nx - chars * size * sx / 2 + n.correction, ny + midRatio * size];
          }
        }
      };
      const assignFamilies = (nodes) => {
        for (const n of nodes ?? []) {
          if (n.markAnchor && Array.isArray(n.children)) {
            const anchor = n.markAnchor;
            const bottom = Number(anchor.bottom) || 0;
            const hasCenter = anchor.centerX != null;
            let right = hasCenter ? Number(anchor.centerX) : Number(anchor.right ?? 0);
            const gap = Number(anchor.gap ?? 0);
            for (let i = 0; i < n.children.length; i += 1) {
              const child = n.children[i];
              if (child.type === "svg") {
                const w = Number(child.width) || 0;
                const h = Number(child.height) || 0;
                child.x = hasCenter && i === 0 ? right - w * 0.5 : right - w;
                child.y = bottom - h;
                right = child.x;
              } else if (child.type === "text") {
                const size = Number.isFinite(child.size) ? child.size : 16;
                const sx = Number.isFinite(child.scaleX) ? child.scaleX : 1;
                const w = size * sx;
                const left2 = hasCenter && i === 0 ? right - w * 0.5 : right - w;
                child.x = left2;
                child.y = bottom;
                child.baseline = [left2, bottom];
                resolveTextNode(child);
                right = left2;
              }
              right -= gap;
            }
          } else if (n.children?.length) {
            assignFamilies(n.children);
          }
          if (n.type === "text") {
            resolveTextNode(n);
          }
        }
      };
      let rawInspectorItems;
      if (pdfPreview) {
        const builtRawInspectorByLocalPage = collectRawInspectorTemplatesByPage(scene, fontDefs, glyphCoverage);
        const builtSyncByLocalPage = /* @__PURE__ */ new Map();
        const builtSyncAll = collectSceneTextGeometry(scene);
        for (const item of builtSyncAll) {
          let bucket = builtSyncByLocalPage.get(item.pageIndex);
          if (!bucket) {
            bucket = [];
            builtSyncByLocalPage.set(item.pageIndex, bucket);
          }
          bucket.push({
            text: item.text ?? null,
            x: item.x,
            y: item.y,
            size: item.size,
            scaleX: item.scaleX ?? 1,
            file: item.source?.file ?? null,
            line: item.source?.line ?? null,
            charIndex: item.source?.charIndex ?? null,
            noteKind: item.source?.noteKind ?? null,
            noteIndex: Number.isInteger(item.source?.noteIndex) ? item.source.noteIndex : null,
            side: item.source?.side ?? null
          });
        }
        const dirtyPdfSet = new Set(dirtyPdfIndices ?? []);
        const filteredPdfPages = [];
        for (let localIdx = 0; localIdx < scene.pages.length; localIdx += 1) {
          const p = scene.pages[localIdx];
          const origIdx = Number.isInteger(p._sourcePageIndex) ? p._sourcePageIndex : localIdx;
          delete p._sourcePageIndex;
          const sKey = syncKeys[origIdx];
          putPageTemplateCache(sKey, {
            width: p.width,
            height: p.height,
            syncTemplates: builtSyncByLocalPage.get(localIdx) ?? [],
            rawInspectorTemplates: builtRawInspectorByLocalPage.get(localIdx) ?? []
          });
          if (dirtyPdfSet.has(origIdx)) {
            filteredPdfPages.push(p);
          }
        }
        scene.pages = filteredPdfPages;
        rawInspectorItems = [];
        for (let i = 0; i < syncKeys.length; i += 1) {
          const tmpl = PAGE_TEMPLATE_CACHE.get(syncKeys[i]);
          if (!tmpl?.rawInspectorTemplates?.length) continue;
          const pageLabel = `Pg ${i + 1}`;
          for (const it of tmpl.rawInspectorTemplates) {
            rawInspectorItems.push({ ...it, pageIndex: i, pageLabel });
          }
        }
      } else {
        for (const p of scene.pages) {
          assignFamilies(p.children);
        }
        rawInspectorItems = collectSceneInspectorItems(scene);
      }
      const resolveSourceSpan = createSourceSpanResolver(loadedFiles, activePath, activeText);
      const inspectorItems = enrichInspectorItemsWithSourceSpans(rawInspectorItems, resolveSourceSpan);
      if (pdfPreview) {
        const syncGeometry2 = [];
        const pageMetrics = [];
        for (let i = 0; i < syncKeys.length; i += 1) {
          const tmpl = PAGE_TEMPLATE_CACHE.get(syncKeys[i]);
          pageMetrics.push({
            index: i,
            width: tmpl?.width ?? 0,
            height: tmpl?.height ?? 0,
            hasDebugOverlay: Boolean(debugOptions?.enabled)
          });
          if (!tmpl?.syncTemplates?.length) continue;
          for (const item of tmpl.syncTemplates) {
            const span = resolveSourceSpan(item.file, item.line, item.charIndex, item.noteKind, item.noteIndex, item.side);
            syncGeometry2.push({
              pageIndex: i,
              text: item.text,
              x: item.x,
              y: item.y,
              size: item.size,
              scaleX: item.scaleX,
              file: item.file,
              line: item.line,
              charIndex: item.charIndex,
              from: span?.from ?? null,
              to: span?.to ?? null
            });
          }
        }
        deduplicateSceneSVGs(scene);
        const problems = collectLayoutProblems(layoutModel, activeSourceMap, entryPath);
        onSuccess(JSON.stringify({
          type: "result",
          scene,
          pageMetrics,
          pageKeys,
          dirtyPageIndices: dirtyPdfIndices,
          pages: [],
          fonts,
          inspectorItems,
          problems,
          syncGeometry: syncGeometry2
        }));
        return;
      }
      const syncGeometry = collectSceneTextGeometry(scene).map((item) => {
        const srcFile = item.source?.file ?? null;
        const srcLine = item.source?.line ?? null;
        const srcCharIndex = item.source?.charIndex ?? null;
        const srcNoteKind = item.source?.noteKind ?? null;
        const srcNoteIndex = Number.isInteger(item.source?.noteIndex) ? item.source.noteIndex : null;
        const srcSide = item.source?.side ?? null;
        const span = resolveSourceSpan(srcFile, srcLine, srcCharIndex, srcNoteKind, srcNoteIndex, srcSide);
        return {
          pageIndex: item.pageIndex,
          text: item.text ?? null,
          x: item.x,
          y: item.y,
          size: item.size,
          scaleX: item.scaleX ?? 1,
          file: srcFile,
          line: srcLine,
          charIndex: srcCharIndex,
          from: span?.from ?? null,
          to: span?.to ?? null
        };
      });
      const textModel = previewTextModel(scene);
      const selectionModel = textModel.entries.map((entry) => ({
        id: entry.id,
        text: entry.text,
        suffix: entry.suffix ?? "",
        breakAfter: Boolean(entry.breakAfter),
        source: entry.source ? {
          file: entry.source.file ?? null,
          line: entry.source.line ?? null,
          charIndex: entry.source.charIndex ?? null
        } : null
      }));
      if (typeof host.writeRenderAsset === "function") {
        const pageMetrics = [];
        for (let idx = 0; idx < scene.pages.length; idx += 1) {
          const page = scene.pages[idx];
          const svg = scenePageSvg(page, /* @__PURE__ */ new Map(), `page-${idx}`, null, { browserText: true });
          host.writeRenderAsset(`page-${idx}.svg`, svg);
          const debugOverlaySvg = debugOptions?.enabled ? buildPageDebugOverlayMarkup(page, layoutModel.items?.[idx] ?? null, context, debugOptions) : "";
          if (debugOverlaySvg) {
            host.writeRenderAsset(`debug-${idx}.svg`, debugOverlaySvg);
          }
          pageMetrics.push({
            index: idx,
            width: page.width,
            height: page.height,
            hasDebugOverlay: Boolean(debugOverlaySvg)
          });
        }
        host.writeRenderAsset("sync.json", JSON.stringify(syncGeometry));
        host.writeRenderAsset("selection.json", JSON.stringify(selectionModel));
        onSuccess(JSON.stringify({ type: "result", streamed: true, pageMetrics, fonts, inspectorItems }));
        return;
      }
      const pages = scene.pages.map((page, idx) => ({
        index: idx,
        width: page.width,
        height: page.height,
        svg: scenePageSvg(page, /* @__PURE__ */ new Map(), `page-${idx}`, null, { browserText: true }),
        debugOverlaySvg: debugOptions?.enabled ? buildPageDebugOverlayMarkup(page, layoutModel.items?.[idx] ?? null, context, debugOptions) : ""
      }));
      onSuccess(JSON.stringify({ type: "result", pages, fonts, inspectorItems, syncGeometry, selectionModel }));
    }).catch((error) => {
      const msg = error instanceof Error ? error.message : String(error);
      if (pdfPreview) {
        const problem = formatEngineErrorAsProblem(error, activeSourceMap, entryPath);
        onSuccess(JSON.stringify({ type: "error", error: msg, problems: [problem] }));
        return;
      }
      onError(msg);
    });
  }
  function collectLayoutProblems(layoutModel, sourceMap, fallbackFile) {
    const problems = [];
    for (const w of layoutModel?.warnings ?? []) {
      const loc = resolveLocation(w?.origin ?? null, w?.lineNumber ?? w?.line ?? null, sourceMap, fallbackFile);
      problems.push({
        level: w?.level === "error" ? "error" : "warning",
        source: w?.source ?? "layout",
        file: loc.file,
        line: loc.line,
        message: String(w?.message ?? w)
      });
    }
    return problems;
  }
  function formatEngineErrorAsProblem(error, sourceMap, fallbackFile) {
    const source = inferErrorSource(error);
    const rawMessage = error instanceof Error ? error.message : String(error);
    const parsedPrefix = parseIncludeLocation(rawMessage, fallbackFile);
    if (parsedPrefix.line !== null) {
      return {
        level: "error",
        source: source === "render" && rawMessage.includes("Image ") ? "image" : source,
        file: parsedPrefix.file,
        line: parsedPrefix.line,
        message: parsedPrefix.message
      };
    }
    const loc = resolveLocation(error?.origin ?? null, error?.lineNumber ?? null, sourceMap, fallbackFile);
    return {
      level: "error",
      source,
      file: loc.file,
      line: loc.line,
      message: rawMessage
    };
  }
  function inferErrorSource(error) {
    if (error?.name === "IncludeResolutionError") return "include";
    if (error?.name === "SyntaxError") return "parser";
    if (error?.name === "LayoutError") return "layout";
    return "render";
  }
  function resolveLocation(origin, lineNumber, sourceMap, fallbackFile) {
    if (origin?.file && Number.isInteger(origin.line) && origin.line > 0) {
      return { file: origin.file, line: origin.line };
    }
    if (Number.isInteger(lineNumber) && lineNumber > 0) {
      const mapped = sourceMap?.[lineNumber - 1];
      if (mapped?.file && Number.isInteger(mapped.line) && mapped.line > 0) {
        return { file: mapped.file, line: mapped.line };
      }
      return { file: fallbackFile, line: lineNumber };
    }
    return { file: fallbackFile, line: null };
  }
  function parseIncludeLocation(message, fallbackFile) {
    const m = String(message).match(/^([^:\n]+\.ctex):(\d+):\s*(.*)$/u);
    if (m) {
      return { file: m[1], line: Number.parseInt(m[2], 10), message: m[3] };
    }
    return { file: fallbackFile, line: null, message: String(message) };
  }
  function diagnose(payloadJson, host, onSuccess, onError) {
    Promise.resolve().then(async () => {
      const input = JSON.parse(payloadJson);
      const hasProjectRoot = Boolean(input.hasProjectRoot);
      const entryPath = input.entryPath || "main.ctex";
      const activePath = input.activePath || "main.ctex";
      const activeText = input.activeText ?? "";
      const problems = [];
      let sourceMap = null;
      try {
        const loadedFiles = /* @__PURE__ */ new Map();
        const loadFile = makeFileLoader(host, activePath, activeText, hasProjectRoot, loadedFiles);
        const entrySource = entryPath === activePath ? activeText : await loadFile(entryPath);
        const expanded = await resolveProjectIncludes({
          entryPath,
          sourceText: entrySource,
          loadFile
        });
        sourceMap = expanded.sourceMap ?? null;
        const context = createLayoutContext();
        const documentModel = parseTextCommandDocument(expanded.sourceText ?? entrySource, null, {
          sourceMap,
          reserveRows: context.grid.reserveRows
        });
        await resolveDocumentImages(documentModel, {
          sourcePath: entryPath,
          loadImage: async (relPath) => {
            const svgText = await loadFile(relPath);
            return parseSvgImageAsset(svgText);
          }
        });
        setFrameMetrics(context, documentModel.geometry?.frame ?? {});
        const pageMode = documentModel.banxinSetup ? "folio" : documentModel.layoutSetup?.format ?? "page";
        const layoutModel = layoutDocument(documentModel, pageMode, { context });
        problems.push(...collectLayoutProblems(layoutModel, sourceMap, entryPath));
      } catch (error) {
        problems.push(formatEngineErrorAsProblem(error, sourceMap, entryPath));
      }
      onSuccess(JSON.stringify({ problems }));
    }).catch((error) => {
      const msg = error instanceof Error ? error.message : String(error);
      onError(msg);
    });
  }
  function inspectGlyphs(payloadJson, host, onSuccess, onError) {
    Promise.resolve().then(async () => {
      const input = JSON.parse(payloadJson);
      const hasProjectRoot = Boolean(input.hasProjectRoot);
      const entryPath = input.entryPath || "main.ctex";
      const activePath = input.activePath || "main.ctex";
      const activeText = input.activeText ?? "";
      const loadedFiles = /* @__PURE__ */ new Map();
      const loadFile = makeFileLoader(host, activePath, activeText, hasProjectRoot, loadedFiles);
      const prepared = await prepareProjectPreview({
        entryPath: hasProjectRoot ? entryPath : null,
        sourcePath: activePath,
        sourceText: activeText,
        loadFile
      });
      const documentModel = parseTextCommandDocument(
        prepared.sourceText ?? activeText,
        prepared.inheritedSetup ?? null,
        { sourceMap: prepared.sourceMap ?? null }
      );
      const { context, mode, borderFromReserveRows } = resolveLayoutContext(
        documentModel,
        null,
        "folio",
        createLayoutContext()
      );
      const layoutModel = layoutDocument(documentModel, mode, {
        context,
        previewFile: prepared.previewFile ?? null,
        borderFromReserveRows
      });
      const scene = buildScene(layoutModel, {
        plainText: true,
        borderMode: false,
        debug: false,
        borderFromReserveRows,
        displayOptions: {},
        geometry: documentModel.geometry ?? null,
        skipReadingOrder: true
      });
      const fontDefs = scene.fontDefinitions ?? {};
      const glyphCoverage = queryHostGlyphCoverage(scene, fontDefs, host);
      const rawByPage = collectRawInspectorTemplatesByPage(scene, fontDefs, glyphCoverage);
      const rawInspectorItems = [];
      for (let i = 0; i < (scene.pages?.length ?? 0); i += 1) {
        const templates = rawByPage.get(i);
        if (!templates?.length) continue;
        const pageLabel = `Pg ${i + 1}`;
        for (const it of templates) {
          rawInspectorItems.push({ ...it, pageIndex: i, pageLabel });
        }
      }
      const resolveSourceSpan = createSourceSpanResolver(loadedFiles, activePath, activeText);
      const inspectorItems = enrichInspectorItemsWithSourceSpans(rawInspectorItems, resolveSourceSpan);
      onSuccess(JSON.stringify({ inspectorItems }));
    }).catch((error) => {
      const msg = error instanceof Error ? error.message : String(error);
      onError(msg);
    });
  }
  function findPreviewTargets(docText, selFrom, selTo, activeFile) {
    const from = Math.max(0, Number(selFrom) || 0);
    const to = Math.max(from, Number(selTo) || from);
    const effectiveTo = to === from ? Math.min(String(docText ?? "").length, from + 1) : to;
    const targets = findParagraphsForEditorRange(String(docText ?? ""), from, effectiveTo).map((t2) => ({
      file: activeFile || null,
      line: t2.line,
      charIndex: t2.charIndex ?? null
    }));
    return JSON.stringify(targets);
  }
  function findSourceRange(docText, sourcesJson) {
    const text = String(docText ?? "");
    let sources = [];
    try {
      sources = JSON.parse(String(sourcesJson ?? "[]"));
    } catch {
      return "null";
    }
    let minFrom = Infinity;
    let maxTo = -Infinity;
    const byLine = /* @__PURE__ */ new Map();
    for (const s of sources ?? []) {
      if (!s || s.line == null) continue;
      if (!byLine.has(s.line)) {
        byLine.set(s.line, scanParagraphCharOffsets(text, s.line));
      }
      const entries = byLine.get(s.line);
      if (!entries?.length) continue;
      const entry = entries.find((e) => e.charIndex === s.charIndex) ?? entries.find((e) => e.isMeta) ?? entries[Math.min(s.charIndex ?? 0, entries.length - 1)];
      if (entry) {
        if (entry.from < minFrom) minFrom = entry.from;
        if (entry.to > maxTo) maxTo = entry.to;
      }
    }
    if (minFrom < Infinity && maxTo >= minFrom) {
      return JSON.stringify({ from: minFrom, to: maxTo });
    }
    return "null";
  }
  function upsertFontSetupEntry2(sourceText, fontInfoJson) {
    let fontInfo = {};
    try {
      fontInfo = JSON.parse(String(fontInfoJson ?? "{}"));
    } catch {
      fontInfo = {};
    }
    const result = upsertFontSetupEntry(String(sourceText ?? ""), fontInfo);
    return JSON.stringify(result);
  }
  function getConfiguredInstalledFonts2(sourceText) {
    const configured = getConfiguredInstalledFonts(String(sourceText ?? ""));
    return JSON.stringify(Object.fromEntries(configured));
  }
  function hasFontSetupBlock2(sourceText) {
    return Boolean(hasFontSetupBlock(String(sourceText ?? "")));
  }
  function renderFishtailPreview(specJson, banxinWidth = 54, dividerStrokeWidth = 1.25) {
    let raw = {};
    try {
      raw = JSON.parse(String(specJson ?? "{}"));
    } catch {
      raw = {};
    }
    const spec = resolveFishtailSpec(raw);
    const w = Number.isFinite(Number(banxinWidth)) && Number(banxinWidth) > 0 ? Number(banxinWidth) : 54;
    const swPx = Number.isFinite(Number(dividerStrokeWidth)) && Number(dividerStrokeWidth) > 0 ? Number(dividerStrokeWidth) : 1.25;
    const geom = computeParametricFishtail(spec, w, swPx);
    return JSON.stringify({
      strokeWidth: geom.strokeWidth,
      viewMinY: geom.viewMinY,
      viewMaxY: geom.viewMaxY,
      viewHeight: geom.viewHeight,
      markup: geom.markup,
      ctexProps: formatFishtailProps(raw)
    });
  }
  function upsertFishtailSetupEntry2(sourceText, entrySpecJson) {
    let entrySpec = {};
    try {
      entrySpec = JSON.parse(String(entrySpecJson ?? "{}"));
    } catch {
      entrySpec = {};
    }
    const result = upsertFishtailSetupEntry(String(sourceText ?? ""), entrySpec);
    return JSON.stringify(result);
  }
  function hasFishtailSetupBlock2(sourceText) {
    return Boolean(hasFishtailSetupBlock(String(sourceText ?? "")));
  }
  function hasBanxinSetupBlock2(sourceText) {
    return Boolean(hasBanxinSetupBlock(String(sourceText ?? "")));
  }
  function formatPreviewSelection(entriesJson, startIndex, startOffset, endIndex, endOffset) {
    let entries = [];
    try {
      entries = JSON.parse(String(entriesJson ?? "[]"));
    } catch {
      return "";
    }
    if (!Array.isArray(entries) || !entries.length) return "";
    const normalized = entries.map((entry, idx) => ({
      id: String(entry.id ?? ""),
      index: idx,
      text: String(entry.text ?? ""),
      suffix: String(entry.suffix ?? ""),
      breakAfter: Boolean(entry.breakAfter),
      source: entry.source ?? null
    }));
    const byId = new Map(normalized.map((entry) => [entry.id, entry]));
    const a = {
      index: Math.max(0, Math.min(normalized.length - 1, Number(startIndex) || 0)),
      offset: Math.max(0, Number(startOffset) || 0)
    };
    const b = {
      index: Math.max(0, Math.min(normalized.length - 1, Number(endIndex) || 0)),
      offset: Math.max(0, Number(endOffset) || 0)
    };
    return previewSelectionText({ entries: normalized, byId }, a, b);
  }
  function getCompletions(docText, pos, explicit, extraSourcesJson, projectFilesJson) {
    let extraSources = [];
    let projectFiles = [];
    try {
      const parsed = JSON.parse(String(extraSourcesJson ?? "[]"));
      if (Array.isArray(parsed)) extraSources = parsed;
    } catch {
    }
    try {
      const parsed = JSON.parse(String(projectFilesJson ?? "[]"));
      if (Array.isArray(parsed)) projectFiles = parsed;
    } catch {
    }
    const result = getCtexCompletions(String(docText ?? ""), Number(pos) || 0, {
      explicit: Boolean(explicit),
      extraSources,
      projectFiles
    });
    return result ? JSON.stringify(result) : "null";
  }
  function getHoverInfo(docText, pos, extraSourcesJson) {
    let extraSources = [];
    try {
      const parsed = JSON.parse(String(extraSourcesJson ?? "[]"));
      if (Array.isArray(parsed)) extraSources = parsed;
    } catch {
    }
    const info = getCtexHoverInfo(String(docText ?? ""), Number(pos) || 0, extraSources);
    return info ? JSON.stringify(info) : "null";
  }
  return __toCommonJS(woodblock_engine_entry_exports);
})();
