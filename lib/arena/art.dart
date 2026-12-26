part of 'robots.dart';

extension _Art on Robot {
  void bearing(double x, double y, double r, Color core) {
    disc(x, y, r, steel, .024);
    disc(x, y, r * .65, inkColor, 0);
    disc(x, y, r * .36, core, 0);
    ink(
      [
        [x - r * .72, y + r * .33],
        [x - r * .34, y + r * .73],
        [x + r * .22, y + r * .77],
      ],
      .018,
      ivory,
    );
  }

  // Replacement equipment shares the original joint and die coordinates.
  // Draw the collar in local arm space so it follows punch extension and recoil.
  void drillTip(double y) {
    if (kit != 'drill') return;
    at(0, y, 0, () {
      plate(steel, [-.22, .015, .22, .015, 0, -.44]);
      facet(ivory, [-.14, -.02, 0, -.39, .015, -.06]);
      for (var i = 0; i < 3; i++) {
        final r = .22 - i * .052, h = -.11 * i;
        plate(steel, [
          -r,
          h - .025,
          r,
          h + .045,
          r - .035,
          h - .063,
          -r + .035,
          h - .11,
        ]);
        seam(ivory, [-r + .025, h - .04, r - .025, h + .026]);
      }
      part(box(-.255, .01, .51, .14), joint, .03);
      seam(amber, [-.2, .073, .2, .073]);
    });
  }

  void barrelSleeve(double x, double y, double rotation) {
    if (kit != 'light') return;
    at(x, y, rotation, () {
      plate(ivory, [
        -.24,
        .05,
        -.18,
        .36,
        .18,
        .36,
        .24,
        .05,
        .18,
        -.03,
        -.18,
        -.03,
      ]);
      part(box(-.16, .055, .32, .19), joint, .02);
      for (var i = 0; i < 2; i++) {
        seam(const Color(0xffffb657), [-.1, .1 + i * .075, .1, .1 + i * .075]);
      }
    });
  }

  _Rig magpie() {
    final red = const Color(0xffb35431),
        shadow = const Color(0xffb28c69),
        light = const Color(0xffffb657);
    void channel(List<Charge>? dice, double x, double y) {
      at(x, y, 0, () {
        plate(joint, [
          -.26,
          .36,
          -.14,
          .51,
          .2,
          .48,
          .255,
          .32,
          .255,
          -.39,
          .12,
          -.51,
          -.22,
          -.48,
          -.26,
          -.31,
        ]);
        facet(red, [-.29, .34, -.23, .43, -.23, -.4, -.31, -.23]);
        seam(const Color(0xfff6c38a), [.24, .31, .24, -.32, .12, -.46]);
        for (var i = 0; i < 2; i++) {
          socket(seated(dice, i), 0, .226 - i * .452, .446, 'claw');
        }
      });
    }

    return _Rig(
      l1: .96,
      l2: 1.08,
      foot: .17,
      stance: .29,
      sx: -.33,
      farX: .34,
      sy: 1.14,
      hx: .29,
      hy: 1.59,
      reach: 3.55,
      rest: {
        'crouch': .32,
        'bend': .11,
        'armLx': -1.23,
        'foreLx': -.61,
        'armRx': .21,
        'foreRx': -1.87,
      },
      thigh: () {
        plate(joint, [
          -.18,
          .08,
          .21,
          0,
          .21,
          -.54,
          .1,
          -.97,
          -.12,
          -.97,
          -.24,
          -.46,
        ]);
        facet(steel, [.06, -.07, .2, -.1, .19, -.53, .07, -.78]);
        plate(ivory, [-.27, .05, .15, .02, .22, -.27, .02, -.51, -.23, -.32]);
        seam(shadow, [-.21, -.26, .04, -.41, .18, -.25]);
        facet(shadow, [-.25, .02, -.16, -.01, -.08, -.33, -.21, -.28]);
        seam(red, [.03, -.09, .12, -.1, .16, -.21]);
        seam(const Color(0xff9aaabc), [-.12, -.46, -.07, -.83]);
      },
      shin: () {
        // Calf housing locks into the ankle fork beneath the white greave.
        plate(joint, [-.15, -.52, -.08, -.95, -.15, -1.09, -.24, -.72]);
        bar(-.155, -.46, -.16, -.85, .065, steel);
        disc(0, 0, .145, steel);
        plate(ivory, [
          -.2,
          -.1,
          .05,
          .19,
          .18,
          .13,
          .22,
          -.07,
          .08,
          -.9,
          .12,
          -1.08,
          -.13,
          -1.08,
          -.15,
          -.67,
        ]);
        facet(shadow, [.04, .13, .18, -.04, .05, -.94, -.05, -.92, -.09, -.3]);
        seam(inkColor, [-.15, -.37, .02, -.23, .05, .09]);
        plate(red, [-.2, -.11, .015, .145, .145, .07, -.02, -.29, -.145, -.43]);
        facet(const Color(0xffff9a52), [
          -.15,
          -.12,
          .02,
          .1,
          .09,
          .06,
          -.09,
          -.17,
        ]);
        bearing(-.06, -.08, .104, joint);
        seam(shadow, [-.12, -.75, .08, -.84]);
      },
      shoe: () {
        plate(joint, [-.24, -.17, -.2, .04, .13, .11, .51, -.08, .52, -.17]);
        plate(ivory, [-.12, .02, .08, .15, .34, .04, .48, -.08, .13, -.06]);
        plate(red, [-.28, -.12, -.23, .13, -.12, .18, -.075, -.095]);
        seam(steel, [.19, -.12, .45, -.12]);
        bearing(-.01, .03, .105, red);
      },
      body: () {
        // Swept stabilizer and narrow articulated waist.
        plate(joint, [-.2, 1.42, -.61, 1.16, -1.38, -.42, -1, -.14, -.37, .6]);
        facet(red, [-.96, .46, -.54, 1.25, -.43, 1.12]);
        plate(steel, [
          -.33,
          .06,
          -.17,
          .81,
          .31,
          .8,
          .19,
          .24,
          .34,
          .05,
          .04,
          -.22,
        ]);
        for (var y = .23; y < .64; y += .14) {
          seam(inkColor, [-.26, y + .09, .22, y]);
        }
        plate(joint, [
          -.43,
          1.21,
          -.18,
          1.5,
          .39,
          1.36,
          .64,
          1.08,
          .34,
          .58,
          .08,
          .46,
          -.34,
          .69,
        ]);
        plate(ivory, [.04, 1.41, .36, 1.54, .67, 1.1, .45, .76, .15, .88]);
        facet(shadow, [.18, .89, .62, 1.13, .44, .78]);
        seam(inkColor, [.15, .9, .62, 1.14]);
        facet(const Color(0xfffffbea), [
          .06,
          1.4,
          .32,
          1.5,
          .23,
          1.21,
          .15,
          .95,
        ]);
        plate(joint, [.21, 1.33, .44, 1.36, .54, 1.2, .21, 1.06]);
        facet(p['life']! != 0 ? light : steel, [
          .24,
          1.28,
          .44,
          1.3,
          .48,
          1.24,
          .24,
          1.18,
        ]);
        mark('hull', .38, 1.24);
        seam(steel, [-.14, .77, .02, .69, .25, .78]);
        seam(steel, [-.15, .66, .02, .58, .21, .68]);
        plate(steel, [.08, 1.36, .23, 1.69, .42, 1.65, .46, 1.39]);
        if (!broken) {
          plate(ivory, [
            -.98,
            1.61,
            -.38,
            1.56,
            .02,
            1.36,
            .11,
            .99,
            -.2,
            .76,
            -.58,
            .93,
          ]);
          facet(shadow, [-.5, .95, -.05, 1.36, .08, 1, -.21, .79]);
          plate(red, [-.49, 1.54, -.32, 1.49, -.28, .82, -.46, .89]);
          facet(const Color(0xfffff9db), [
            -.93,
            1.586,
            -.52,
            1.53,
            -.53,
            1.43,
            -.79,
            1.45,
          ]);
          facet(const Color(0xff9c3727), [
            -.46,
            1.22,
            -.33,
            1.34,
            -.31,
            .87,
            -.43,
            .91,
          ]);
          seam(shadow, [-.8, 1.41, -.56, 1.37, -.53, 1.04]);
          facet(joint, [-.27, 1.43, -.05, 1.33, .035, 1.09, -.23, 1.19]);
          for (var i = 0; i < 3; i++) {
            seam(steel, [
              -.23 + i * .066,
              1.36 - i * .025,
              -.2 + i * .066,
              1.24 - i * .024,
            ]);
          }
        }
        plate(joint, [
          -.32,
          .15,
          .05,
          .23,
          .34,
          .1,
          .29,
          -.09,
          .01,
          -.2,
          -.33,
          -.05,
        ]);
        facet(shadow, [-.27, .13, .05, .19, .02, .03, -.22, -.005]);
        facet(ivory, [.06, .18, .31, .09, .25, -.04, .04, .025]);
        // A travelling hinge ties the feather-shaped guard to the spine.
        final a = p['shield']!;
        final hingeX = -1.04 + 2.47 * a,
            hingeY = .09 + sin(a * pi) * .72 + a * .63;
        bar(-.43, 1.06, hingeX, hingeY + .32, .19, joint);
        bar(-.42, .92, hingeX, hingeY + .17, .085, steel);
        bearing(-.43, 1.06, .138, red);
        at(hingeX, hingeY, .2 * (1 - a), () {
          skew(.86 + .14 * a, .10 * (1 - a), 1);
          // The feather's central spar doubles as the shield receiver.
          plate(steel, [
            -.38,
            .62,
            .11,
            .88,
            .43,
            .55,
            .37,
            -.38,
            -.29,
            -1.36,
            -.17,
            -.6,
          ]);
          plate(ivory, [
            -.38,
            .63,
            .01,
            .82,
            .32,
            .55,
            .28,
            -.4,
            -.34,
            -1.3,
            -.27,
            -.43,
          ]);
          facet(shadow, [-.28, -1.14, .21, -.46, -.14, -.35]);
          plate(red, [-.35, .48, -.56, .99, .13, .71, .21, .43]);
          seam(light, [-.45, .87, -.1, .67]);
          bearing(.02, .555, .114, steel);
          channel(dice['shield'], -.015, -.035);
          plate(red, [-.29, -.45, .24, -.48, -.26, -.85, -.19, -.61]);
          seam(inkColor, [-.26, -1.02, .19, -.57]);
          if (kit == 'armour') {
            plate(steel, [
              .24,
              .55,
              .44,
              .34,
              .4,
              -.42,
              -.27,
              -1.36,
              .28,
              -.34,
            ]);
            seam(light, [.34, .24, .33, -.32]);
          }
          mark('shield', 0, .11);
        });
      },
      head: () {
        // Split ceramic crest and the swept counterweight from the cover.
        bar(-.15, -.22, .02, .25, .12, joint);
        bar(.13, -.2, -.08, .19, .065, steel);
        plate(joint, [-.65, .22, .16, .38, .38, .27, .36, -.35, -.08, -.08]);
        plate(red, [-.76, .26, -.04, .4, -.16, .19, -.52, .15]);
        facet(const Color(0xffe18b58), [-.66, .26, -.08, .38, -.15, .32]);
        seam(inkColor, [-.38, .18, -.21, .31]);
        plate(ivory, [.26, .38, .43, .29, .4, -.32, .32, .05]);
        plate(ivory, [
          -.32,
          .23,
          -.12,
          .32,
          .16,
          .59,
          .18,
          .06,
          .36,
          -.38,
          -.22,
          -.01,
        ]);
        facet(shadow, [-.22, -.01, -.28, .14, .12, -.13, .32, -.34]);
        plate(joint, [-.2, .22, .105, .27, .1, -.05, -.075, -.01]);
        for (final [x, y] in <List<double>>[
          [-.122, .176],
          [.057, .194],
          [-.021, .11],
          [-.055, .04],
          [.054, .023],
        ]) {
          disc(x, y, .026, ivory, 0);
        }
        final lens = p['life']! != 0 ? light : steel;
        bar(.224, .26, .226, .082, .043, lens);
        bar(.303, .106, .31, -.086, .043, lens);
        if (p['life']! != 0) beacon(.25, .1, .16, light);
      },
      armL: (_, _) {
        plate(ivory, [-.28, .07, -.18, .39, .12, .45, .37, .1, .16, -.18]);
        bar(0, 0, 0, -.8, .26, steel);
        plate(red, [-.17, -.18, .15, -.26, .17, -.54, -.11, -.66]);
        bearing(0, -.8, .18, red);
        at(
          0,
          -.8,
          p['foreLx']!,
          () => at(0, p['gun']!, 0, () {
            plate(joint, [
              -.24,
              .04,
              .18,
              .08,
              .3,
              -.12,
              .28,
              -.9,
              .13,
              -1.07,
              -.24,
              -.98,
              -.32,
              -.27,
            ]);
            part(box(-.13, -1.35, .26, .36), steel);
            part(box(-.175, -1.4, .35, .16), red);
            seam(ivory, [.22, -.13, .23, -.81, .1, -.97]);
            facet(steel, [
              -.2,
              -.03,
              -.24,
              -.31,
              -.2,
              -.92,
              -.12,
              -.95,
              -.12,
              -.16,
            ]);
            seam(inkColor, [-.13, -1.15, .13, -1.15]);
            facet(const Color(0xffffba75), [
              -.14,
              -1.27,
              .14,
              -1.27,
              .14,
              -1.31,
              -.14,
              -1.31,
            ]);
            // End cap faces the opponent, showing the bore on its narrow plane.
            c.save();
            c.translate(0, 1.4);
            c.scale(1, .46);
            disc(0, 0, .174, steel, .032);
            disc(0, 0, .12, inkColor, 0);
            disc(0, 0, .062, amber, 0);
            c.restore();
            plate(ivory, [
              -.35,
              -.04,
              -.22,
              .13,
              .24,
              .11,
              .36,
              -.12,
              .28,
              -.92,
              .16,
              -1.08,
              -.26,
              -.99,
            ]);
            channel(dice['cannon'], 0, -.51);
            plate(red, [
              -.32,
              -.1,
              -.27,
              .09,
              .21,
              .12,
              .29,
              -.05,
              .12,
              -.01,
              -.17,
              -.02,
            ]);
            barrelSleeve(0, -1.34, 0);
            mark('muzzle', 0, -1.4);
            mark('cannon', 0, -.52);
          }),
        );
      },
      armR: () {
        mark('armR', 0, 0);
        bar(0, 0, 0, -.71, .23, joint);
        plate(steel, [
          -.13,
          -.05,
          .13,
          -.14,
          .16,
          -.51,
          -.09,
          -.63,
          -.19,
          -.48,
        ]);
        bearing(0, 0, .155, red);
        seam(const Color(0xff9eafbe), [-.09, -.21, -.1, -.48]);
        seam(inkColor, [.04, -.2, .06, -.49]);
        at(0, -.71, p['foreRx']!, () {
          c.scale(1.04, .95);
          bar(0, 0, 0, -.77 - p['fist']!, .24, steel);
          at(0, -p['fist']!, 0, () {
            plate(steel, [
              -.18,
              -1.04,
              .18,
              -1.04,
              .17,
              -1.29,
              .04,
              -1.39,
              -.2,
              -1.31,
            ]);
            seam(inkColor, [-.05, -1.17, -.06, -1.35]);
            plate(ivory, [
              -.16,
              .1,
              .26,
              -.04,
              .31,
              -.88,
              .19,
              -1.13,
              -.19,
              -1.1,
              -.32,
              -.2,
            ]);
            facet(shadow, [-.16, .06, -.28, -.21, -.17, -1.07, -.1, -.98]);
            plate(red, [-.36, -.19, -.18, -.07, -.16, -1.04, -.31, -.89]);
            channel(dice['fist'], 0, -.585);
            for (var i = 0; i < 3; i++) {
              seam(const Color(0xff8d96a2), [
                -.095 + i * .083,
                -1.16,
                -.1 + i * .083,
                -1.29,
              ]);
            }
            facet(const Color(0xff715e62), [
              -.29,
              -.22,
              -.17,
              -1.08,
              .18,
              -1.12,
              .13,
              -1.19,
              -.23,
              -1.13,
            ]);
            seam(ivory, [.22, -.09, .283, -.85]);
            plate(red, [
              .22,
              -.87,
              .31,
              -.94,
              .28,
              -1.38,
              .1,
              -1.48,
              .17,
              -1.31,
              .14,
              -1.05,
            ]);
            plate(ivory, [
              -.21,
              -.99,
              -.14,
              -1.13,
              -.14,
              -1.29,
              -.06,
              -1.46,
              -.24,
              -1.34,
              -.29,
              -1.08,
            ]);
            bearing(0, -.025, .118, steel);
            drillTip(-1.35);
            if (big != null) die(c, 0, -1.18, big!.s, big!.v, 'gold');
            mark('fist', 0, -1.34);
          });
        });
      },
    );
  }

  // Spark's circular capacitor, turbine joints and segmented gold fairings
  // share the same cross section from the helmet down to the ankle drives.
  _Rig spark() {
    final gold = const Color(0xffe3a03c),
        goldShade = const Color(0xffa6592b),
        trim = const Color(0xfffee0a5),
        carbon = const Color(0xff243537),
        violet = const Color(0xff61716b),
        arc = const Color(0xff92dbbf);
    void turbine(double x, double y, double r, bool lit) {
      disc(x, y, r, carbon);
      disc(x, y, r * .78, violet, 0);
      disc(x, y, r * .61, inkColor, 0);
      disc(x, y, r * .42, lit ? arc : steel, 0);
      disc(x, y, r * .22, lit ? const Color(0xffeaffff) : carbon, 0);
      ink(
        [
          [x - r * .76, y + r * .2],
          [x - r * .48, y + r * .6],
          [x, y + r * .77],
        ],
        .018,
        trim,
      );
    }

    void coil(List<Charge>? dice) {
      // Twin windings run under the glove and the induction barrel.
      part(box(-.278, -1.13, .556, .995), carbon, .155);
      for (var side in [-1, 1]) {
        seam(arc, [side * .274, -.34, side * .3, -.59, side * .269, -.88]);
        facet(goldShade, [
          side * .25,
          -.49,
          side * .34,
          -.63,
          side * .25,
          -.72,
        ]);
      }
      for (var i = 0; i < 2; i++) {
        socket(seated(dice, i), 0, -.38 - i * .48, .484, 'rotor');
      }
    }

    return _Rig(
      l1: .83,
      l2: 1.04,
      foot: .19,
      stance: .48,
      sx: -.25,
      farX: .34,
      sy: .91,
      hx: .33,
      hy: 1.38,
      reach: 3.28,
      rest: {
        'crouch': .56,
        'bend': .18,
        'armLx': -1.06,
        'foreLx': -.88,
        'armRx': .78,
        'foreRx': -1.94,
      },
      thigh: () {
        bar(0, 0, 0, -.83, .26, carbon);
        part(
          [
            [-.18, .04],
            [.17, .12],
            [.26, -.24],
            [.12, -.65],
            [-.14, -.62],
            [-.25, -.21],
          ],
          gold,
          .1,
        );
        facet(goldShade, [-.22, -.21, -.07, -.38, .12, -.58, -.13, -.6]);
        seam(trim, [.14, .04, .21, -.22, .13, -.42]);
        turbine(0, -.08, .15, true);
        seam(inkColor, [-.15, -.34, .08, -.46, .18, -.4]);
      },
      shin: () {
        bar(0, 0, 0, -1.04, .2, steel);
        bar(-.1, -.18, -.19, -.86, .075, violet);
        part(
          [
            [-.16, .02],
            [.13, .16],
            [.26, -.07],
            [.09, -.72],
            [-.1, -.58],
            [-.24, -.27],
          ],
          carbon,
          .08,
        );
        plate(gold, [
          -.21,
          -.21,
          -.34,
          -.04,
          -.04,
          -.11,
          .24,
          -.04,
          .17,
          -.39,
          .01,
          -.62,
          -.12,
          -.4,
        ]);
        facet(goldShade, [-.19, -.23, .03, -.34, .15, -.29, .01, -.57]);
        seam(trim, [.05, -.16, .2, -.1, .16, -.26]);
        turbine(0, 0, .135, true);
        plate(carbon, [
          -.22,
          -.74,
          .12,
          -.64,
          .18,
          -1.03,
          -.19,
          -1.11,
          -.29,
          -.93,
        ]);
        seam(arc, [-.18, -.83, .06, -.77]);
      },
      shoe: () {
        plate(carbon, [-.26, -.19, -.23, .08, .05, .12, .55, -.075, .58, -.19]);
        plate(gold, [.01, .07, .18, .07, .51, -.05, .48, -.12, .16, -.09]);
        seam(arc, [.12, -.145, .43, -.16]);
        turbine(-.065, .015, .126, true);
      },
      body: () {
        final charge = p['life']! != 0 ? arc : steel;
        // The capacitor rides a two-link boom. Its inner hub holds the
        // shield dice even while the unit folds it forward to block.
        final a = p['shield']!,
            x = -1.1 + 2.45 * a,
            y = .83 + .52 * sin(pi * a);
        final ex = (x - .31) / 2, ey = .39 - .19 * sin(pi * a);
        bar(-.31, .9, ex, ey, .18, steel);
        bar(ex, ey, x, y, .14, carbon);
        turbine(ex, ey, .115, p['life']! != 0);
        at(x, y, 0, () {
          disc(0, 0, .73, carbon);
          if (kit == 'armour') disc(0, 0, .845, steel);
          disc(0, 0, .64, charge, 0);
          disc(0, 0, .58, inkColor, 0);
          for (var i = 0; i < 6; i++) {
            at(0, 0, i * pi / 3, () {
              part(
                [
                  [-.29, .66],
                  [-.16, .81],
                  [.22, .78],
                  [.34, .61],
                  [.23, .55],
                  [-.21, .58],
                ],
                gold,
                .055,
              );
              facet(trim, [-.22, .68, -.14, .765, .16, .74, .04, .7]);
              facet(goldShade, [-.16, .6, .24, .64, .21, .57]);
            });
          }
          // Two opposing cells rotate around the capacitor bearing.
          at(0, 0, -.16 + a * .55, () {
            part(box(-.286, -.574, .572, 1.148), violet, .22);
            for (var i = 0; i < 2; i++) {
              socket(
                seated(dice['shield'], i),
                0,
                .299 - i * .598,
                .51,
                'rotor',
              );
            }
            turbine(0, 0, .082, p['life']! != 0);
          });
          mark('shield', 0, 0);
        });
        part(
          [
            [-.42, .14],
            [-.29, .86],
            [.31, 1.03],
            [.29, .23],
            [.12, -.2],
            [-.26, -.17],
          ],
          carbon,
          .125,
        );
        for (var j = 0; j < 3; j++) {
          seam(violet, [
            -.24,
            .22 + j * .11,
            .14,
            .16 + j * .11,
            .27,
            .26 + j * .11,
          ]);
        }
        plate(gold, [
          -.41,
          .18,
          -.18,
          .245,
          .19,
          .2,
          .38,
          .08,
          .16,
          -.11,
          -.18,
          -.15,
        ]);
        facet(goldShade, [-.36, .12, .27, .085, .14, -.08, -.18, -.13]);
        bar(.12, 1.04, .34, 1.48, .35, steel);
        part(
          [
            [-.5, 1.02],
            [-.18, 1.35],
            [.41, 1.26],
            [.74, .96],
            [.51, .56],
            [.19, .37],
            [-.29, .49],
          ],
          carbon,
          .18,
        );
        part(
          [
            [-.29, 1.23],
            [.25, 1.33],
            [.71, 1.09],
            [.69, .74],
            [.26, .48],
            [.03, .68],
          ],
          gold,
          .12,
        );
        facet(goldShade, [.13, .75, .67, .91, .65, .75, .26, .53]);
        seam(trim, [.12, 1.26, .37, 1.22, .63, 1.08]);
        plate(carbon, [.16, 1.12, .63, 1, .57, .86, .28, .81]);
        mark('hull', .44, .96);
        seam(charge, [.29, 1.02, .53, .96, .38, .91]);
      },
      head: () {
        // A single recessed optic under a continuous helmet rim.
        part(
          [
            [-.52, .1],
            [-.39, .46],
            [-.1, .63],
            [.32, .59],
            [.58, .39],
            [.54, .015],
            [.17, -.17],
            [-.28, -.12],
          ],
          carbon,
          .18,
        );
        part(
          [
            [-.57, .12],
            [-.42, .51],
            [-.19, .7],
            [.23, .66],
            [.54, .46],
            [.65, .29],
            [.05, .37],
            [-.17, .16],
          ],
          gold,
          .14,
        );
        facet(trim, [-.42, .46, -.16, .63, .2, .61, .36, .5, -.09, .55]);
        facet(goldShade, [-.5, .18, -.06, .34, .39, .36, -.04, .41, -.47, .33]);
        part(
          [
            [.02, .26],
            [.57, .24],
            [.48, -.01],
            [.21, -.095],
            [-.05, .03],
          ],
          inkColor,
          .1,
        );
        at(.33, .115, 0, () {
          c.scale(.74, 1);
          disc(0, 0, .14, p['life']! != 0 ? arc : steel, 0);
          disc(0, 0, .081, carbon, 0);
          disc(.024, .02, .05, ivory, 0);
          if (p['life']! != 0) beacon(0, 0, .31, arc);
        });
        turbine(-.254, .12, .217, p['life']! != 0);
        seam(gold, [-.01, -.07, .17, -.125, .33, -.09]);
      },
      armL: (_, _) {
        bar(0, 0, 0, -.71, .32, carbon);
        plate(gold, [
          -.17,
          .03,
          .15,
          .05,
          .2,
          -.36,
          .11,
          -.69,
          -.13,
          -.65,
          -.22,
          -.23,
        ]);
        seam(arc, [-.08, -.29, -.035, -.56]);
        turbine(0, 0, .25, p['life']! != 0);
        at(0, -.71, p['foreLx']!, () {
          bar(0, 0, 0, -.95, .26, violet);
          at(0, p['gun']!, 0, () {
            part(
              [
                [-.3, .09],
                [.24, .11],
                [.38, -.31],
                [.32, -1.1],
                [.12, -1.27],
                [-.34, -1.12],
                [-.38, -.3],
              ],
              gold,
              .1,
            );
            coil(dice['cannon']);
            part(box(-.258, -1.39, .516, .27), carbon, .055);
            for (var i = 0; i < 3; i++) {
              part(box(-.233, -1.19 - .075 * i, .466, .042), arc, .01);
            }
            barrelSleeve(0, -1.47, 0);
            mark('muzzle', 0, kit == 'light' ? -1.5 : -1.39);
            mark('cannon', 0, -.63);
          });
          turbine(0, 0, .16, p['life']! != 0);
        });
      },
      armR: () {
        mark('armR', 0, 0);
        bar(0, 0, 0, -.72, .26, carbon);
        plate(violet, [-.17, -.17, .13, -.2, .14, -.49, -.1, -.59]);
        at(0, -.72, p['foreRx']!, () {
          bar(0, 0, 0, -.83 - p['fist']!, .23, steel);
          at(0, -p['fist']!, 0, () {
            part(
              [
                [-.3, .06],
                [.28, .12],
                [.39, -.42],
                [.25, -1.03],
                [-.27, -1.07],
                [-.4, -.48],
              ],
              gold,
              .15,
            );
            facet(goldShade, [-.36, -.42, -.2, -.25, -.21, -.93, -.27, -.99]);
            seam(trim, [.26, -.11, .33, -.42, .25, -.78]);
            coil(dice['fist']);
            part(box(-.29, -1.33, .58, .24), carbon, .07);
            for (var j = 0; j < 3; j++) {
              part(box(-.24 + j * .16, -1.4, .15, .24), violet, .04);
            }
            seam(arc, [-.24, -1.14, .24, -1.14]);
            drillTip(-1.4);
            if (big != null) die(c, 0, -1.26, big!.s, big!.v, 'gold');
            mark('fist', 0, -1.4);
          });
          turbine(0, 0, .15, p['life']! != 0);
        });
        if (!broken) disc(0, 0, .36, gold);
        turbine(0, 0, .269, p['life']! != 0);
      },
    );
  }

  // In local space the opponent is always to the right. Project the
  // shield out from its grip, leaving the near edge visible behind the
  // face. The face, sockets and impact anchor inherit the same transform.
  void shieldPlane(Color rim, Color highlight, double guard) {
    final width = .61 - .08 * guard;
    final depth = .24 + .035 * guard;
    c.translate(depth / 2, .018);
    skew(width, -.17, 1);
    final back = -depth / width;
    final rise = .04 - .17 * back;
    plate(rim, [
      back - .34,
      .66 + rise,
      back,
      1 + rise,
      0,
      1,
      -.33,
      -.58,
      0,
      -1,
      back,
      -1 + rise,
      back - .34,
      -.58 + rise,
    ]);
    facet(highlight, [
      back - .32,
      .65 + rise,
      back,
      .97 + rise,
      0,
      .97,
      -.32,
      .65,
    ]);
    for (final y in [-.48, .47]) {
      seam(inkColor, [back - .33, y + rise, -.31, y]);
      seam(highlight, [back - .31, y + rise + .035, -.32, y + .035]);
    }
  }

  _Rig anvil(bool player) {
    final blue = const Color(0xff42606a),
        navy = const Color(0xff263741),
        edge = const Color(0xff8c9990);
    void cassette(
      List<Charge> dice,
      double x,
      double y, [
      bool across = false,
    ]) {
      at(x, y, across ? -pi / 2 : 0, () {
        part(box(-.284, -.534, .568, 1.068), navy, .085);
        for (final side in [-1, 1]) {
          seam(edge, [.251 * side, .42, .251 * side, -.42]);
          facet(ivory, [
            -.192,
            .49 * side,
            .191,
            .49 * side,
            .139,
            .438 * side,
            -.139,
            .438 * side,
          ]);
        }
        for (var i = 0; i < 2; i++) {
          socket(seated(dice, i), 0, .223 - i * .446, .44, 'steel', !player);
        }
      });
    }

    return _Rig(
      l1: .83,
      l2: .94,
      foot: .23,
      stance: .34,
      hipOffset: .31,
      sx: -.58,
      farX: .69,
      sy: 1.22,
      hx: .42,
      hy: 1.57,
      reach: 3.45,
      rest: {
        'crouch': .38,
        'bend': .035,
        'armLx': -1.06,
        'foreLx': -.7,
        'armRx': .46,
        'foreRx': -1.49,
      },
      thigh: () {
        plate(navy, [-.28, .05, .27, .03, .28, -.7, .11, -.96, -.24, -.85]);
        plate(blue, [-.34, .04, .29, .09, .31, -.52, .18, -.85, -.25, -.69]);
        facet(navy, [-.31, .01, -.17, -.56, .21, -.79, -.26, -.66]);
        seam(edge, [-.25, .01, .24, .055]);
        plate(navy, [-.26, -.06, .02, -.04, .13, -.34, -.18, -.54]);
        for (var i = 0; i < 3; i++) {
          seam(edge, [-.18, -.15 - i * .1, .01, -.12 - i * .1]);
        }
        facet(edge, [.15, .045, .26, .048, .27, -.44]);
      },
      shin: () {
        bar(-.29, -.12, -.33, -.8, .146, steel);
        plate(blue, [
          -.31,
          .02,
          -.48,
          -.19,
          -.45,
          -.82,
          -.28,
          -.91,
          -.15,
          -.62,
        ]);
        seam(edge, [-.42, -.24, -.41, -.73]);
        plate(navy, [
          -.29,
          -.09,
          -.18,
          .15,
          .23,
          .16,
          .32,
          -.07,
          .23,
          -.42,
          .37,
          -.97,
          -.36,
          -.97,
        ]);
        facet(blue, [-.15, -.25, .2, -.14, .16, -.53, .28, -.88, -.18, -.88]);
        plate(ivory, [
          -.18,
          .08,
          .04,
          .21,
          .21,
          .12,
          .18,
          -.16,
          .02,
          -.29,
          -.15,
          -.18,
        ]);
        facet(const Color(0xffb6a599), [
          -.14,
          -.12,
          .16,
          .03,
          .14,
          -.16,
          .02,
          -.26,
        ]);
        for (var i = 0; i < 3; i++) {
          seam(inkColor, [-.12, -.51 - i * .09, .1, -.49 - i * .09]);
        }
      },
      shoe: () {
        plate(steel, [-.37, .07, .27, .1, .55, -.08, .59, -.21, -.39, -.21]);
        part(box(-.43, -.23, 1.04, .115), joint, .035);
        for (var i = 0; i < 5; i++) {
          seam(steel, [-.35 + i * .2, -.15, -.31 + i * .2, -.215]);
        }
        plate(blue, [-.35, -.105, -.3, .13, .08, .19, .48, .03, .55, -.12]);
        seam(edge, [.15, .12, .46, .005]);
        bearing(-.11, .025, .13, amber);
      },
      body: () {
        plate(navy, [-.46, .18, .48, .19, .55, -.21, -.55, -.24]);
        part(box(-.35, .05, .69, .7), steel);
        for (var y = .16; y < .6; y += .12) {
          seam(inkColor, [-.33, y, .33, y]);
        }
        plate(blue, [
          -.92,
          1.34,
          -.51,
          1.82,
          .35,
          1.69,
          .98,
          1.27,
          .73,
          .64,
          .28,
          .36,
          -.38,
          .39,
          -.78,
          .7,
        ]);
        facet(navy, [-.76, .72, -.37, .41, .24, .39, .52, .84, -.81, 1.03]);
        seam(inkColor, [-.82, 1.05, .45, .91]);
        facet(edge, [-.52, 1.79, .33, 1.66, .18, 1.56, -.31, 1.59]);
        plate(navy, [-.36, 1.52, .15, 1.48, .04, 1.29, -.35, 1.31]);
        for (var i = 0; i < 4; i++) {
          seam(edge, [-.24 + i * .09, 1.47, -.28 + i * .09, 1.35]);
        }
        facet(const Color(0xff152340), [
          -.14,
          .94,
          -.03,
          1.21,
          .11,
          1.05,
          .04,
          .54,
          -.05,
          .48,
        ]);
        seam(edge, [-.08, .89, -.04, .62, .06, .51]);
        plate(navy, [-.32, .18, .32, .18, .23, -.1, -.22, -.1]);
        seam(edge, [-.24, .105, .24, .105]);
        facet(blue, [.12, .16, .32, .18, .23, -.1, .12, -.09]);
        seam(inkColor, [.12, .16, .12, -.09]);
        for (var i = 0; i < 3; i++) {
          seam(inkColor, [-.56 + i * .06, .87 - i * .1, -.18, .84 - i * .1]);
        }
        plate(navy, [
          .19,
          1.35,
          .98,
          1.25,
          .77,
          .66,
          .35,
          .36,
          .11,
          .43,
          -.03,
          1,
        ]);
        // The front plate is oblique. Project the bezel, fasteners and lamp
        // together so all three share the same elliptical cross section.
        c.save();
        c.translate(.51, -.91);
        skew(.67, -.14, 1);
        c.translate(-.54, .91);
        mark('hull', .54, .91);
        disc(.54, .91, .28, inkColor);
        disc(.54, .91, .235, navy, 0);
        disc(.54, .91, .206, steel, 0);
        for (var i = 0; i < 8; i++) {
          final a = i * pi / 4;
          disc(.54 + .258 * cos(a), .91 + .258 * sin(a), .022, edge, 0);
        }
        disc(.54, .91, .172, p['life']! != 0 ? amber : joint, 0);
        disc(
          .56,
          .92,
          .105,
          p['life']! != 0 ? const Color(0xfffff1b0) : steel,
          0,
        );
        if (p['life']! != 0) beacon(.54, .91, .36, amber);
        c.restore();
        facet(edge, [.22, 1.3, .82, 1.24, .37, 1.19, .16, 1.12]);
        seam(edge, [.23, .65, .36, .5, .62, .62]);
        seam(ivory, [.21, 1.36, .98, 1.26, .77, .68]);
        // A trunnion rises from the rear in the cuirass. Only the barrel
        // recoils, leaving the feed block seated above the shoulder.
        final rounds = dice[player ? 'cannon' : 'gun'] ?? <Charge>[];
        plate(navy, [
          -1.03,
          .97,
          -1.07,
          1.89,
          -.73,
          2.14,
          -.21,
          1.87,
          -.12,
          1.44,
          -.43,
          1.03,
        ]);
        plate(blue, [
          -1.08,
          1.27,
          -1.03,
          1.83,
          -.81,
          2.02,
          -.33,
          1.67,
          -.57,
          1.34,
        ]);
        seam(edge, [-1, 1.45, -.96, 1.79, -.83, 1.89]);
        bearing(-.72, 1.66, .205, amber);
        at(-.65, 2.16, -.20, () {
          at(-p['gun']!, 0, 0, () {
            plate(steel, [
              .11,
              .17,
              1.08,
              .17,
              1.19,
              .11,
              1.19,
              -.13,
              .08,
              -.16,
            ]);
            facet(joint, [.42, -.055, 1.11, -.055, 1.11, -.14, .46, -.14]);
            for (var i = 0; i < 3; i++) {
              part(box(.5 + i * .125, -.18, .072, .375), navy, .018);
            }
            plate(blue, [
              .92,
              .21,
              1.26,
              .21,
              1.38,
              .126,
              1.38,
              -.15,
              1.26,
              -.22,
              .92,
              -.22,
            ]);
            seam(edge, [.97, .15, 1.23, .15, 1.32, .085]);
            part(box(1.06, -.21, .095, .41), amber, .015);
            part(box(1.30, -.125, .13, .245), joint, .025);
            part(box(1.38, -.073, .045, .149), amber, .01);
            barrelSleeve(1.13, 0, -pi / 2);
            mark('muzzle', 1.43, 0);
          });
          plate(navy, [
            -.73,
            .21,
            -.57,
            .38,
            .31,
            .38,
            .52,
            .18,
            .52,
            -.18,
            .28,
            -.37,
            -.58,
            -.37,
            -.73,
            -.21,
          ]);
          plate(blue, [-.69, .22, -.55, .34, .32, .34, .42, .2, -.58, .2]);
          facet(amber, [-.706, .2, -.62, .26, -.62, -.26, -.706, -.16]);
          if (rounds.length > 2) {
            part(box(-.665, -.416, 1.05, .832), navy, .11);
            magazine(rounds, -.14, 0, .98, .774, 'steel', .44);
          } else {
            cassette(rounds, -.12, 0, true);
          }
          mark('cannon', 0, 0);
        });
      },
      head: () {
        plate(navy, [
          -.34,
          -.08,
          -.35,
          .24,
          -.16,
          .43,
          .27,
          .39,
          .46,
          .16,
          .33,
          -.09,
        ]);
        facet(edge, [-.27, .27, -.14, .4, .24, .35, .32, .26]);
        plate(amber, [-.18, .29, -.13, .404, .09, .39, .12, .27]);
        plate(navy, [
          -.29,
          .08,
          -.18,
          .36,
          .13,
          .41,
          .34,
          .18,
          .32,
          -.07,
          .09,
          -.14,
          -.26,
          -.08,
        ]);
        facet(blue, [-.17, .34, .12, .39, .32, .18, -.17, .12]);
        seam(ivory, [-.14, .36, .13, .4, .32, .18]);
        facet(navy, [.19, .3, .33, .18, .32, -.054, .18, -.105]);
        plate(inkColor, [-.15, .14, .37, .19, .31, .02, -.04, -.01]);
        facet(p['life']! != 0 ? const Color(0xffff5335) : steel, [
          .013,
          .118,
          .34,
          .165,
          .31,
          .065,
          .08,
          .04,
        ]);
        facet(joint, [.21, .013, .31, .028, .29, -.057, .19, -.09]);
        bearing(-.174, .15, .09, edge);
        seam(edge, [-.19, -.035, .065, -.087, .26, -.036]);
        if (p['life']! != 0) {
          beacon(.22, .105, .19, const Color(0xffff4224));
          seam(const Color(0xffffd2a1), [.14, .103, .3, .127]);
        }
      },
      shieldPose: () {
        final g = player ? p['shield']! : p['guardArm']!;
        return [1.32 + .34 * g, .13 + .54 * g, -.095 + .07 * g];
      },
      armL: (x, y) {
        // Solve the elbow behind the shield from two equal rigid links.
        final length = sqrt(x * x + y * y);
        final offset = sqrt(max(0, .79 * .79 - length * length / 4)) / length;
        final ex = x / 2 + y * offset, ey = y / 2 - x * offset;
        bar(0, 0, ex, ey, .32, joint);
        bar(ex, ey, x, y, .31, steel);
        bearing(ex, ey, .2, edge);
        plate(blue, [
          -.21,
          .36,
          .12,
          .41,
          .45,
          .19,
          .46,
          -.1,
          .1,
          -.32,
          -.23,
          -.19,
        ]);
        seam(edge, [.1, .37, .41, .16, .42, -.08]);
      },
      armR: () {
        mark('armR', 0, 0);
        bar(0, 0, 0, -.83, .35, steel);
        at(0, -.83, p['foreRx']!, () {
          c.scale(.92, 1);
          bar(0, 0, 0, -.9 - p['fist']!, .34, steel);
          at(0, -p['fist']!, 0, () {
            part(box(-.31, -1.59, .62, .56), steel, .11);
            for (var i = 0; i < 3; i++) {
              seam(inkColor, [-.1, -1.24 - i * .13, .29, -1.24 - i * .13]);
            }
            seam(ivory, [-.29, -1.23, -.29, -1.49, -.18, -1.57, .22, -1.57]);
            plate(blue, [
              -.26,
              .06,
              .29,
              .03,
              .42,
              -.3,
              .41,
              -1.04,
              .31,
              -1.17,
              -.33,
              -1.17,
              -.42,
              -.85,
              -.38,
              -.24,
            ]);
            part(box(-.36, -1.19, .73, .14), ivory);
            part(box(-.255, -1, .51, .9), navy);
            seam(edge, [-.32, -.18, -.36, -.77, -.29, -1.03]);
            seam(inkColor, [.31, -.26, .31, -.9]);
            bearing(0, -.01, .114, amber);
            final dice = this.dice[player ? 'fist' : 'arm'] ?? <Charge>[];
            drillTip(-1.55);
            if (big != null) {
              die(c, 0, -1.27, big!.s, big!.v, 'gold');
            } else if (dice.length > 2) {
              part(box(-.4, -1.084, .8, .985), navy, .09);
              magazine(dice, 0, -.596, .756, .92, 'steel', .42);
            } else {
              cassette(dice, 0, -.574);
            }
            mark('fist', 0, -1.58);
          });
        });
        if (!broken) {
          at(0, 0, -p['armRx']!, () {
            plate(blue, [
              -.37,
              .32,
              -.06,
              .53,
              .36,
              .28,
              .22,
              -.25,
              -.18,
              -.36,
              -.4,
              -.01,
            ]);
            plate(ivory, [
              -.39,
              .03,
              -.18,
              -.21,
              .25,
              -.17,
              .19,
              -.36,
              -.2,
              -.42,
              -.41,
              -.09,
            ]);
            seam(ivory, [-.35, .32, -.06, .5, .29, .3]);
            facet(edge, [-.33, .29, -.06, .48, .28, .27, -.07, .34]);
            facet(navy, [
              -.36,
              .23,
              -.13,
              .08,
              .29,
              .14,
              .22,
              -.15,
              -.18,
              -.19,
              -.36,
              .01,
            ]);
            seam(inkColor, [-.35, .15, -.12, .01, .27, .08]);
            for (var i = 0; i < 3; i++) {
              seam(ivory, [-.13 + i * .09, .24, -.09 + i * .09, .14]);
            }
          });
        }
      },
      front: () {
        final [sx, sy, turn] = _rig.shieldPose!();
        at(sx, sy, turn, () {
          c.scale(1, .96);
          final guard = player ? p['shield']! : p['guardArm']!;
          c.scale(1, 1.25);
          shieldPlane(navy, edge, guard);
          c.scale(1, .8);
          plate(steel, [
            -.4,
            .97,
            -.22,
            1.22,
            .22,
            1.22,
            .39,
            1,
            .39,
            -.8,
            .16,
            -1.28,
            -.17,
            -1.28,
            -.4,
            -.91,
          ]);
          plate(ivory, [
            -.29,
            1.03,
            -.14,
            1.23,
            .26,
            1.23,
            .43,
            .96,
            .43,
            -.87,
            .21,
            -1.28,
            -.09,
            -1.28,
            -.29,
            -.89,
          ]);
          plate(blue, [
            -.19,
            .94,
            -.09,
            1.1,
            .2,
            1.1,
            .31,
            .92,
            .31,
            -.82,
            .14,
            -1.15,
            0,
            -1.15,
            -.19,
            -.82,
          ]);
          facet(navy, [
            -.17,
            -.81,
            -.17,
            .16,
            .28,
            .49,
            .27,
            -.81,
            .12,
            -1.11,
            .01,
            -1.11,
          ]);
          facet(edge, [-.15, .9, -.063, 1.06, .16, 1.06, .24, .93, .01, .98]);
          seam(inkColor, [-.16, .53, .06, .37, .28, .55]);
          seam(edge, [-.15, -.41, .06, -.56, .27, -.39]);
          for (var i = 0; i < 3; i++) {
            seam(inkColor, [-.096, -.6 - i * .085, .19, -.6 - i * .085]);
          }
          seam(const Color(0xfffff7d8), [.29, 1.08, .397, .93, .397, -.76]);
          facet(amber, [.002, -.85, .112, -.85, .055, -1.035]);
          plate(navy, [
            -.29,
            .49,
            .055,
            .75,
            .39,
            .51,
            .39,
            -.5,
            .055,
            -.77,
            -.29,
            -.5,
          ]);
          for (final side in [-1, 1]) {
            seam(edge, [-.236, .48 * side, .055, .65 * side, .32, .48 * side]);
            bearing(.055, .814 * side, .109, amber);
          }
          if (kit == 'armour') {
            for (var i = 0; i < 4; i++) {
              part(box(.21, .48 - i * .38, .19, .34), steel, .035);
            }
            seam(const Color(0xffffb657), [.32, .78, .32, -.61]);
          }
          cassette(dice[player ? 'shield' : 'wall'] ?? <Charge>[], .055, 0);
          mark('shield', .055, 0);
        });
      },
    );
  }

  // Invaders use the same pose channels, impact anchors and projected plate
  // highlights as the human rigs. Rigid links meet at the pivots beneath the blades.
  _Rig invader(String kind) {
    final collector = kind == 'collector',
        clasp = kind == 'clasp',
        needle = kind == 'needle',
        siphon = kind == 'siphon';
    // Shell, exposed ribs, enamel and polished edges.
    final (shell, rib, enamel, edge) = switch (kind) {
      'needle' => const (
        Color(0xff35485e),
        Color(0xff54799a),
        Color(0xffc7dfeb),
        Color(0xff92c8e9),
      ),
      'clasp' => const (
        Color(0xff833735),
        Color(0xffc44b30),
        Color(0xffee663b),
        Color(0xffffba64),
      ),
      'siphon' => const (
        Color(0xff17545b),
        Color(0xff248783),
        Color(0xff56bda9),
        Color(0xff9af9cf),
      ),
      _ => const (
        Color(0xff503047),
        Color(0xff833b47),
        Color(0xffedac45),
        Color(0xffffdb86),
      ),
    };
    const lens = Color(0xffff6d48);
    void panel(Path outline, Color color) {
      outline.close();
      paintPanel(outline, color);
    }

    // Chips belong to the plate so they stay put as the joint moves.
    void chip(double x, double y) {
      at(x, y, 0, () {
        facet(joint, [-.045, .014, -.015, .003, .007, .023, -.006, -.018]);
        disc(.027, -.032, .009, joint, 0);
      });
    }

    void carapace() {
      final breadth = needle
          ? .79
          : siphon
          ? 1.0
          : 1.22;
      c.save();
      c.scale(breadth, 1);
      // A curved steel belly under the original pointed breastplate.
      part(
        [
          [-.79, .04],
          [-.54, .49],
          [-.15, .68],
          [.56, .49],
          [.82, .04],
          [.64, -.37],
          [.09, -.87],
          [-.51, -.58],
          [-.74, -.34],
        ],
        shell,
        .31,
      );
      panel(
        Path()
          ..moveTo(-.74, -.07)
          ..quadraticBezierTo(-.36, -.39, .07, -.37)
          ..quadraticBezierTo(-.24, .27, .12, .78)
          ..quadraticBezierTo(-.86, .54, -.74, -.07),
        joint,
      );
      // Overlapping bands wrap from the spine towards the lens.
      for (var i = 0; i < 3; i++) {
        at(-.7 + i * .085, .19 - i * .21, 0, () {
          panel(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(.31, -.04, .59, .25)
              ..lineTo(.62, .43)
              ..quadraticBezierTo(.33, .12, .024, .14),
            i == 1 ? shell : rib,
          );
          c.drawPath(
            Path()
              ..moveTo(.045, .024)
              ..quadraticBezierTo(.29, .01, .52, .212),
            stroke(tone(edge), .013),
          );
          disc(.105, -.067, .022, joint, 0);
        });
      }
      // Rolled upper shell, with a shaded lip above the recessed optic.
      panel(
        Path()
          ..moveTo(-.79, -.035)
          ..cubicTo(-.72, -.66, -.07, -.94, .57, -.47)
          ..lineTo(.76, -.16)
          ..quadraticBezierTo(.04, -.59, -.34, -.11)
          ..lineTo(-.42, .015),
        enamel,
      );
      panel(
        Path()
          ..moveTo(-.78, -.042)
          ..quadraticBezierTo(-.5, -.23, -.35, -.17)
          ..lineTo(-.42, .015),
        edge,
      );
      c.drawPath(
        Path()
          ..moveTo(-.72, -.2)
          ..quadraticBezierTo(-.48, -.66, -.01, -.613),
        stroke(tone(ivory), .012),
      );
      c.drawPath(
        Path()
          ..moveTo(-.25, -.615)
          ..quadraticBezierTo(-.43, -.51, -.49, -.188),
        stroke(inkColor, .009),
      );
      chip(-.53, .192);
      chip(-.32, .38);
      chip(-.264, .59);
      chip(.31, .458);
      chip(.18, .55);
      disc(-.595, .247, .032, steel, .012);
      c.restore();

      // Project the complete bezel, including its bolts and glass.
      c.save();
      c.translate(.29, 0);
      skew(needle ? .72 : .81, -.14, 1);
      mark('hull', .1, 0);
      final live = p['life']! != 0;
      if (clasp) {
        part(box(-.53, -.32, 1.12, .64), rib, .09);
        part(box(-.46, -.23, .98, .46), inkColor, .06);
        for (final x in [-.27, .03, .33]) {
          bar(x, -.12, x + .05, .12, .13, live ? amber : steel);
        }
        c.restore();
        return;
      }
      disc(0, 0, .49, inkColor);
      disc(.018, 0, .446, shell, 0);
      disc(.042, 0, .369, edge, .02);
      disc(.067, 0, .314, joint, .021);
      for (var i = 0; i < 6; i++) {
        final angle = i * pi / 3;
        disc(.015 + .406 * cos(angle), .406 * sin(angle), .022, enamel, .01);
      }
      if (siphon) {
        at(.067, 0, live ? t : 0, () {
          for (var i = 0; i < 6; i++) {
            at(0, 0, pi * i / 3, () {
              plate(live ? edge : steel, [
                0,
                .07,
                -.16,
                .24,
                .015,
                .29,
                .07,
                .12,
              ]);
            });
          }
        });
        bearing(.067, 0, .1, live ? edge : steel);
        c.restore();
        return;
      }
      disc(.1, 0, .222, live ? const Color(0xffbe5429) : steel, .018);
      if (live) {
        disc(.12, .014, .145, const Color(0xffffa149), 0);
        disc(.155, .075, .052, ivory, 0);
        seam(ivory, [.045, .13, .08, .146, .12, .15]);
        beacon(.12, 0, .39, lens);
      }
      c.restore();
    }

    // Only the free blades come to a point. A load-bearing blade
    // ends at the centre of the next joint in the chain.
    void blade(double length, {bool link = false}) {
      if (link) bar(0, 0, 0, -length, .19, joint);
      plate(shell, [
        -.14,
        .12,
        .17,
        .03,
        .21,
        -length * .53,
        if (link) ...[.105, -length, -.105, -length] else ...[-.14, -length],
        -.04,
        -length * .54,
      ]);
      facet(edge, [
        .12,
        -.04,
        .18,
        -length * .53,
        link ? .065 : -.11,
        -length * .92,
        .06,
        -length * .49,
      ]);
      seam(inkColor, [-.06, -.09, .1, -length * .48]);
      if (link) {
        part(
          [
            [-.15, -.14],
            [.13, -.12],
            [.205, -.36],
            [.135, -.53],
            [-.115, -.43],
          ],
          rib,
          .075,
        );
        seam(edge, [-.083, -.167, .074, -.163, .14, -.327]);
        disc(-.078, -.22, .021, joint, .008);
        chip(.092, -.43);
        bar(-.064, -.47, -.058, -length + .105, .045, steel);
        seam(edge, [-.067, -.51, -.064, -length + .16]);
      }
      bearing(0, 0, link ? .137 : .11, link ? edge : lens);
    }

    return _Rig(
      l1: .87,
      l2: .84,
      foot: .38,
      stance: needle ? .28 : .33,
      hipOffset: needle ? .30 : .21,
      sx: needle ? -.54 : -.48,
      sy: 1.02,
      farX: needle ? .52 : .43,
      hx: needle ? .23 : .16,
      hy: 1.51,
      reach: 3.45,
      rest: {
        'crouch': .36,
        'bend': .04,
        'armLx': -.78,
        'foreLx': -.94,
        'armRx': .5,
        'foreRx': -1.3,
      },
      thigh: () {
        blade(.87, link: true);
      },
      shin: () {
        blade(.84, link: true);
        if (clasp) {
          part(box(-.21, -.74, .45, .71), shell, .08);
          part(box(-.19, -.56, .41, .51), rib, .055);
          for (final h in [-.22, -.39]) {
            bar(-.12, h, .15, h + .05, .067, joint);
          }
          bearing(0, 0, .17, edge);
        } else if (collector) {
          plate(enamel, [
            -.24,
            .06,
            0,
            .23,
            .25,
            .05,
            .18,
            -.4,
            0,
            -.68,
            -.18,
            -.4,
          ]);
          facet(rib, [-.16, -.13, .15, -.13, 0, -.51]);
          bearing(0, 0, .14, lens);
        }
      },
      shoe: () {
        if (clasp) {
          part(box(-.29, -.38, .78, .29), joint, .055);
          plate(rib, [-.27, -.25, -.18, .04, .09, .04, .46, -.25]);
          seam(edge, [.13, -.04, .34, -.21]);
          bearing(-.05, -.09, .12, amber);
          return;
        }
        // Articulated talons continue the blade shins down to the deck.
        plate(joint, [-.13, .2, .1, .13, .16, -.22, -.17, -.21]);
        plate(shell, [
          -.19,
          -.12,
          .08,
          -.05,
          .43,
          -.38,
          .14,
          -.38,
          -.04,
          -.24,
          -.18,
          -.38,
          -.32,
          -.38,
        ]);
        facet(edge, [.04, -.12, .13, -.15, .33, -.34, .17, -.31]);
        bearing(-.03, -.14, .097, lens);
      },
      body: () {
        final y = .74, t = this.t * p['life']!;
        if (collector) {
          disc(0, y, 1.25, joint);
          disc(0, y, 1.16, shell);
          disc(0, y, .98, inkColor);
          for (var i = 0; i < 12; i++) {
            if (broken && (i == 2 || i == 7)) continue;
            at(0, y, pi * i / 6 + t * .14, () {
              plate(shell, [
                -.23,
                1.01,
                -.3,
                1.31,
                .08,
                1.5,
                .29,
                1.17,
                .19,
                1.02,
              ]);
              facet(edge, [-.25, 1.29, .08, 1.46, .17, 1.32, -.13, 1.2]);
              seam(lens, [-.2, 1.04, .18, 1.07]);
            });
          }
        }
        if (needle) {
          // Swept stabilisers on the scout.
          for (final angle in [-.15, .63]) {
            at(-.32, y, angle + .04 * sin(t * 2), () {
              plate(shell, [0, .28, -1.49, .95, -.97, .19, -.21, -.19]);
              facet(enamel, [-.22, .33, -1.42, .89, -.98, .49]);
              seam(edge, [-1.12, .49, -.9, .23, -.48, .08]);
            });
          }
        } else if (clasp) {
          // A stepped counterweight behind the clamp.
          for (var i = 0; i < 2; i++) {
            at(-1.04 + i * .36, y - .48 + i * .17, 0, () {
              part(box(-.25, 0, .49, 1.41), shell, .09);
              part(box(-.25, .33, .49, 1.02), rib, .08);
              for (final h in [.61, .86, 1.11]) {
                bar(-.16, h, .13, h + .09, .105, joint);
                seam(edge, [-.15, h + .06, .13, h + .15]);
              }
            });
          }
        } else if (siphon) {
          // Two pressure vessels with glass level gauges.
          for (var i = 0; i < 2; i++) {
            at(-.78 - i * .28, y + .39 - i * .59, -.34 - i * .61, () {
              bar(0, -.54, 0, .61, .72, shell);
              bar(0, -.33, 0, .45, .56, rib);
              bar(0, -.32, 0, .41, .26, joint);
              bar(0, -.31, 0, .29, .14, p['life']! != 0 ? edge : steel);
              for (final h in [-.49, .58]) {
                part(box(-.38, h - .08, .76, .16), enamel, .06);
              }
              bearing(0, .82, .14, edge);
            });
          }
        }
        at(0, y, 0, carapace);
        if (siphon) {
          // Vent exhausts through the upper back while the gun is stowed.
          at(-.56, 1.26, -.42, () {
            part(box(-.18, -.16, .36, .29), joint, .04);
            for (final h in [-.09, 0.0, .09]) {
              seam(edge, [-.125, h, .125, h]);
            }
            mark('vent', 0, .13);
          });
        }
        // A dorsal launcher straddles the back ridge, clear in the eye and guard.
        at(-.59 - p['gun']! * .5, 2.08, 0, () {
          const emitter = 1.54;
          final rounds = dice['gun'] ?? <Charge>[];
          if (rounds.isNotEmpty || p['gun']! != 0) {
            bar(.24, -.61, -.075, -.14, .21, steel);
            bearing(.11, -.42, .135, lens);
            plate(joint, [
              -.73,
              .06,
              -.48,
              .35,
              .33,
              .34,
              .81,
              .13,
              1.62,
              .1,
              1.55,
              -.08,
              .45,
              -.09,
              .19,
              -.34,
              -.45,
              -.34,
            ]);
            plate(shell, [
              -.76,
              .02,
              -.46,
              .37,
              .3,
              .35,
              .72,
              .14,
              .32,
              -.29,
              -.48,
              -.33,
            ]);
            facet(edge, [-.62, .16, -.43, .31, .26, .3, .51, .19, -.45, .22]);
            for (final side in [-1, 1]) {
              plate(shell, [
                .48,
                .08 * side,
                .74,
                .238 * side,
                1.71,
                .084 * side,
                .93,
                .038 * side,
              ]);
              seam(edge, [.7, .168 * side, 1.45, .082 * side]);
            }
            seam(lens, [.99, 0, emitter, 0]);
            if (rounds.length == 1) {
              for (final side in [-1, 1]) {
                final x = -.04 + side * .3;
                seam(edge, [x + side * .065, .15, x, 0, x + side * .065, -.15]);
                seam(inkColor, [
                  x + side * .15,
                  .115,
                  x + side * .09,
                  0,
                  x + side * .15,
                  -.115,
                ]);
              }
            }
            if (rounds.length > 2) {
              plate(shell, [
                -.686,
                .04,
                -.48,
                .462,
                .32,
                .456,
                .568,
                .15,
                .462,
                -.36,
                .16,
                -.48,
                -.48,
                -.438,
              ]);
              seam(edge, [-.52, .338, -.436, .41, .26, .403]);
            }
            magazine(
              rounds,
              -.04,
              .005,
              .96,
              rounds.length > 2 ? .748 : .5,
              'seed',
              .472,
            );
          }
          mark('muzzle', emitter, 0);
        });
      },
      head: () {
        bar(-.15, -.23, -.15, .08, .18, joint);
        bar(-.09, -.2, .13, .06, .055, steel);
        final light = p['life']! != 0 ? lens : steel;
        if (clasp) {
          part(box(-.42, -.12, .98, .49), shell, .08);
          part(box(-.36, -.04, .94, .25), inkColor, .04);
          bar(.04, .08, .47, .08, .095, light);
          plate(enamel, [-.49, .19, -.34, .46, .41, .46, .73, .21]);
          seam(edge, [-.38, .32, -.31, .41, .39, .41]);
          return;
        }
        if (siphon) {
          disc(0, .11, .35, shell);
          bar(.02, .12, .38, .12, .45, enamel);
          bearing(.4, .12, .24, light);
          disc(.43, .14, .115, light);
          return;
        }
        if (collector) {
          plate(enamel, [
            -.52,
            .59,
            -.19,
            .32,
            0,
            .67,
            .2,
            .33,
            .49,
            .54,
            .34,
            -.13,
            -.34,
            -.13,
          ]);
          plate(shell, [-.36, .3, 0, .16, .38, .29, .22, -.16, -.18, -.16]);
          bar(-.12, .035, .24, .08, .089, light);
          return;
        }
        plate(joint, [-.51, .46, .13, .18, .63, -.1, -.21, -.13]);
        panel(
          Path()
            ..moveTo(-.51, -.46)
            ..quadraticBezierTo(.04, -.32, .63, .1)
            ..lineTo(.06, -.016)
            ..lineTo(-.25, .018),
          rib,
        );
        facet(edge, [-.44, .41, -.06, .252, .31, .065, -.12, .225]);
        plate(enamel, [-.47, .416, -.09, .19, .025, .035, -.22, -.105]);
        chip(-.223, .129);
        disc(-.156, .043, .027, joint, 0);
        seam(lens, [.05, -.025, .44, -.069]);
        mark('scanner', .44, -.069);
      },
      armL: (_, _) {
        blade(.88, link: true);
        at(0, -.88, p['foreLx']!, () => blade(.96));
      },
      armR: () {
        mark('armR', 0, 0);
        blade(.85, link: true);
        // A small shoulder cap follows the arm instead of the torso.
        part(
          [
            [-.23, .01],
            [-.16, .215],
            [.12, .235],
            [.28, .02],
            [.21, -.32],
            [.05, -.21],
            [-.195, -.19],
          ],
          enamel,
          .146,
        );
        bearing(0, 0, .118, edge);
        chip(.144, .064);
        at(0, -.85, p['foreRx']!, () {
          if (needle) c.scale(.86, 1);
          bar(0, 0, 0, -.95 - p['fist']!, .22, steel);
          at(0, -p['fist']!, 0, () {
            final strike = dice['arm'] ?? <Charge>[];
            // Recess the amber cells between two load-bearing mandibles.
            plate(joint, [
              -.22,
              .015,
              .24,
              .015,
              .456,
              -.352,
              .425,
              -.91,
              .21,
              -1.26,
              -.26,
              -1.24,
              -.458,
              -.77,
              -.43,
              -.28,
            ]);
            for (final side in [-1, 1]) {
              if (needle) {
                plate(enamel, [0, -.97, side * .21, -1.12, 0, -1.94]);
              } else if (clasp) {
                at(0, 0, 0, () {
                  c.scale(side.toDouble(), 1);
                  plate(rib, [
                    .14,
                    -.86,
                    .42,
                    -.58,
                    .72,
                    -1.24,
                    .22,
                    -1.87,
                    .34,
                    -1.29,
                  ]);
                  facet(edge, [.37, -1.23, .53, -1.33, .24, -1.8]);
                  bearing(.37, -.98, .14, amber);
                });
              } else if (siphon) {
                bar(side * .19, -1.06, side * .31, -1.57, .2, shell);
                bar(0, -1.54, side * .42, -1.54, .18, enamel);
              } else {
                at(side * .27, -1.085, side * .36, () {
                  c.scale(side.toDouble(), 1);
                  blade(.67);
                });
              }
              panel(
                Path()
                  ..moveTo(side * .16, -.055)
                  ..quadraticBezierTo(side * .67, .135, side * .423, .97)
                  ..lineTo(side * .275, 1.02)
                  ..quadraticBezierTo(side * .46, .34, side * .16, -.055),
                shell,
              );
              facet(edge, [
                side * .286,
                -.012,
                side * .462,
                -.49,
                side * .412,
                -.69,
                side * .38,
                -.39,
              ]);
              seam(lens, [side * .423, -.59, side * .36, -.894]);
            }
            if (strike.length == 1) {
              for (final dir in [-1, 1]) {
                final y = -.57 + dir * .32;
                facet(shell, [
                  -.31,
                  y + dir * .18,
                  0,
                  y,
                  .31,
                  y + dir * .18,
                  .15,
                  y + dir * .24,
                  -.15,
                  y + dir * .24,
                ]);
                seam(edge, [
                  -.21,
                  y + dir * .17,
                  0,
                  y + dir * .067,
                  .21,
                  y + dir * .17,
                ]);
              }
            }
            if (strike.length > 2) {
              magazine(strike, 0, -.576, .792, .928, 'seed', .39);
            } else if (strike.isNotEmpty) {
              magazine(strike, 0, -.57, .565, .938, 'seed', .531);
            } else {
              bearing(0, -.57, .235, lens);
            }
            mark('fist', 0, -1.58);
          });
        });
      },
      front: () {
        final wall = dice['wall'] ?? <Charge>[];
        final reach = needle ? 1.21 : 1.34;
        at(reach + .455 * p['guardArm']!, .44 + .16 * p['guardArm']!, 0, () {
          if (wall.isNotEmpty) {
            // The guard grows from the chest on an articulated rib.
            bar(-.66, -.132, -.15, .083, .13, joint);
            bearing(-.56, -.117, .083, edge);
            shieldPlane(joint, edge, p['guardArm']!);
            final span = collector
                ? .54
                : needle
                ? .385
                : .48;
            plate(joint, [
              -.34,
              .69,
              0,
              1.015,
              .353,
              .63,
              .33,
              -.55,
              0,
              -.994,
              -.334,
              -.58,
            ]);
            for (final side in [-1, 1]) {
              plate(shell, [
                0,
                .916,
                side * span,
                .574,
                side * (span - .05),
                -.59,
                0,
                -.98,
                side * .29,
                -.492,
                side * .29,
                .502,
              ]);
              seam(edge, [
                side * .08,
                .794,
                side * (span - .042),
                .543,
                side * (span - .072),
                -.32,
              ]);
              if (kind == 'clasp') {
                plate(shell, [
                  side * .32,
                  .27,
                  side * .68,
                  .72,
                  side * .45,
                  -.24,
                  side * .32,
                  -.46,
                ]);
                seam(edge, [side * .36, .15, side * .579, .493]);
              } else if (siphon) {
                bar(side * .39, -.34, side * .45, .27, .088, steel);
                seam(edge, [side * .39, -.32, side * .45, .25]);
              } else if (collector) {
                for (final y in [-.34, 0, .34]) {
                  plate(shell, [
                    side * .35,
                    y + .11,
                    side * .611,
                    y + .208,
                    side * .493,
                    y - .11,
                    side * .38,
                    y - .16,
                  ]);
                  seam(edge, [side * .4, y + .074, side * .55, y + .14]);
                }
              }
            }
            seam(lens, [-.145, .593, 0, .693, .145, .593]);
            seam(lens, [-.132, -.563, 0, -.692, .132, -.563]);
            if (wall.length == 1) {
              for (final side in [-1, 1]) {
                facet(shell, [
                  -.208,
                  side * .55,
                  0,
                  side * .644,
                  .209,
                  side * .55,
                  0,
                  side * .27,
                ]);
                seam(edge, [
                  -.14,
                  side * .437,
                  0,
                  side * .34,
                  .14,
                  side * .437,
                ]);
              }
            }
            magazine(wall, 0, .012, .56, 1.024, 'seed', .52);
          }
          mark('shield', 0, 0);
        });
      },
    );
  }
}
