# -*- coding: utf-8 -*-
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audit_quizzes as aq


def _make_q(
    qid,
    fan_id='aqidah',
    level_id='aqidah_l1',
    difficulty=1,
    correct_idx=0,
    question='ما الفرق الدقيق بين توحيد الربوبية وتوحيد الألوهية في تقرير القرآن؟',
    options=None,
    lesson='توحيد الربوبية إفراد الله بأفعاله وتوحيد الألوهية إفراد الله بأفعال العباد.',
    evidence='قال تعالى: ﴿إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ﴾ [الفاتحة: 5]',
    reference='العقيدة الواسطية لشيخ الإسلام ابن تيمية',
):
    opts = options or [
        'إفراد الله بأفعاله وإفراده بالعبادة',
        'تفريق الصفات عن الأسماء الحسنى',
        'قصر التوحيد على الإقرار بالخالقية',
        'جعل الشفاعة شرطاً في أصل الربوبية',
    ]
    return {
        'id': qid,
        'fanId': fan_id,
        'levelId': level_id,
        'difficulty': difficulty,
        'question': question,
        'options': opts,
        'correctIndex': correct_idx,
        'lesson': lesson,
        'evidence': evidence,
        'reference': reference,
    }


class TestAuditQuizzesGates(unittest.TestCase):
    def test_doctrinal_gate_flags_unrefuted_deviant_aqeedah_and_allows_refutation(self):
        deviant_q = _make_q(
            'bad_aq_1',
            options=[
                'أن الاستواء بمعنى الاستيلاء والملك المطلق على الخلق',
                'إثبات الاستواء على الوجه اللائق بجلال الله تعالى',
                'تفريق الاستواء إلى استوائين متناقضين في النص',
                'جعل الاستواء من باب الأفعال الاختيارية العارضة',
            ],
            correct_idx=0,
            lesson='القول الصحيح عند المتكلمين أن الاستواء بمعنى الاستيلاء.',
        )
        errs = aq.check_ahl_sunnah_doctrinal_safety(deviant_q, strict=True)
        self.assertTrue(len(errs) >= 1)

        # Same term in a distractor while correct answer affirms Sunnah & lesson refutes it -> OK
        sunni_q = _make_q(
            'good_aq_1',
            options=[
                'إثبات علو الله واستوائه حقيقة على الوجه اللائق بجلاله',
                'تأويل الاستواء بمعنى الاستيلاء دفعاً للتشبيه بزعمهم',
                'تفويض اللفظ مع اعتقاد خلو النص من معنى معلوم إطلاقاً',
                'حمل الاستواء على المماثلة الحسية لصفات المخلوقين',
            ],
            correct_idx=0,
            lesson='يبطل أهل السنة تأويل الجهمية بأن الاستواء بمعنى الاستيلاء؛ لأنه تحريف للنص عن ظاهره.',
        )
        errs_ok = aq.check_ahl_sunnah_doctrinal_safety(sunni_q, strict=True)
        self.assertEqual(errs_ok, [])

    def test_doctrinal_gate_flags_fabricated_and_strict_weak_hadiths(self):
        fab_q = _make_q(
            'fab_1',
            evidence='روي مرفوعاً: اطلبوا العلم ولو بالصين.',
        )
        self.assertTrue(aq.check_ahl_sunnah_doctrinal_safety(fab_q, strict=False))

        weak_strict_q = _make_q(
            'weak_1',
            options=[
                'الدعاء مخ العبادة ولا يجوز صرفه لغير الله تعالى',
                'الدعاء مستحب في النوافل دون الفرائض اليومية الخمس',
                'الدعاء يغني عن العمل الصالح في سائر العبادات',
                'الدعاء مقصور على طلب الحاجات الدنيوية العاجلة فقط',
            ],
            correct_idx=0,
        )
        self.assertEqual(aq.check_ahl_sunnah_doctrinal_safety(weak_strict_q, strict=False), [])
        self.assertTrue(aq.check_ahl_sunnah_doctrinal_safety(weak_strict_q, strict=True))

    def test_strict_gate_rejects_length_giveaway_cartoon_distractor_and_templates(self):
        long_q = _make_q(
            'len_1',
            options=[
                'تقرير مطول جداً فيه شرح كامل وتفصيلي للقاعدة والأدلة والشروط جميعاً بلا اختصار',
                'قول خاطئ أول',
                'قول خاطئ ثانٍ',
                'قول خاطئ ثالث',
            ],
            correct_idx=0,
        )
        errs = aq.check_strict_difficulty_bank({'usul': [long_q]}, {'usul': 1})
        self.assertTrue(any('length giveaway' in e for e in errs))

        cartoon_q = _make_q(
            'cart_1',
            options=[
                'إثبات القاعدة الشرعية بضوابطها المعتبرة',
                'خرافة لا أصل لها في كتب السلف',
                'قول محتمل غير راجح في الفروع',
                'ترجيح مرجوح في المسائل الظنية',
            ],
            correct_idx=0,
        )
        errs_cart = aq.check_strict_difficulty_bank({'usul': [cartoon_q]}, {'usul': 1})
        self.assertTrue(any('cartoon distractor' in e for e in errs_cart))

        tmpl_q = _make_q(
            'tmpl_1',
            question='ما هو المذهب السني الصحيح في مسألة: عذاب القبر؟',
        )
        errs_tmpl = aq.check_strict_difficulty_bank({'usul': [tmpl_q]}, {'usul': 1})
        self.assertTrue(any('boilerplate template' in e for e in errs_tmpl))

    def test_strict_gate_passes_monotonic_balanced_bank_and_rejects_easy_mastery(self):
        # Build a clean 6-level bank (16 questions/level) for 'usul' with equal-length options
        def build_bank(mastery_diff=5):
            qs = []
            tier_for_lvl = {1: 1, 2: 2, 3: 3, 4: 3, 5: 4, 6: mastery_diff}
            for lvl in range(1, 7):
                for idx in range(16):
                    ci = idx % 4
                    opts = [
                        'ضابط أصولي مقرر في دلالة الأمر المطلق',
                        'ضابط أصولي مقرر في دلالة النهي المقيد',
                        'ضابط أصولي مقرر في حمل المجمل على المبين',
                        'ضابط أصولي مقرر في تخصيص العام بالقياس',
                    ]
                    qs.append(_make_q(
                        f'u_{lvl}_{idx}',
                        fan_id='usul',
                        level_id=f'usul_l{lvl}',
                        difficulty=tier_for_lvl[lvl],
                        correct_idx=ci,
                        options=opts,
                    ))
            return qs

        ok_errs = aq.check_strict_difficulty_bank({'usul': build_bank(mastery_diff=5)}, {'usul': 6})
        self.assertEqual(ok_errs, [])

        bad_errs = aq.check_strict_difficulty_bank({'usul': build_bank(mastery_diff=2)}, {'usul': 6})
        self.assertTrue(any('Mastery' in e or 'easy' in e for e in bad_errs))

    def test_rejects_stem_answer_leakage(self):
        qs = []
        for idx in range(16):
            ci = idx % 4
            opts = [
                'مسألة أصولية معتبرة في دلالة العام المستغرق',
                'مسألة فقهية فرعية في أبواب السلم والصرف',
                'مسألة نحوية متعلقة برفع المضارع المعتل',
                'مسألة تاريخية في وقائع السيرة المدنية',
            ]
            q = _make_q(
                f'lk_{idx}',
                fan_id='usul',
                level_id='usul_l1',
                difficulty=1,
                correct_idx=ci,
                options=opts,
            )
            q['lesson'] = (
                'تتنوع مسائل الفنون الشرعية في الاستدلال والجمع بين النصوص والأحكام '
                'المقررة لدى المحققين من العلماء في كل باب معتبر.'
            )
            qs.append(q)

        # Inject a question echoing keywords unique to correct option
        leaked = qs[0]
        leaked['correctIndex'] = 0
        leaked['question'] = 'ما الضابط المقرر في دلالة العام المستغرق عند محققي الأصول؟'
        errs = aq.check_strict_difficulty_bank({'usul': qs}, {'usul': 1})
        self.assertTrue(
            any('leakage' in e or 'verbatim' in e for e in errs),
            f"Expected stem leakage error, got: {errs}",
        )

    def test_rejects_shallow_copy_answer_lesson(self):
        qs = []
        for idx in range(16):
            ci = idx % 4
            opts = [
                'إفراد الله تعالى بالعبادة واجتناب الشركيات كلها',
                'الاقتصار على الإقرار بالخالق دون اتباع الرسل',
                'الجمع بين النفي والإثبات في باب الأسماء فقط',
                'تقديم الرأي العقلي على صريح الوحي عند التعارض',
            ]
            q = _make_q(
                f'ls_{idx}',
                fan_id='aqidah',
                level_id='aqidah_l1',
                difficulty=1,
                correct_idx=ci,
                options=opts,
            )
            q['lesson'] = (
                'التزام المنهج الحق يثمر طمأنينة القلب وصلاح العمل واستقامة السلوك '
                'في العبادات والمعاملات على بصيرة وهداية ربانية.'
            )
            qs.append(q)

        qs[0]['lesson'] = 'فضيلة عظيمة: ' + qs[0]['options'][qs[0]['correctIndex']]
        errs = aq.check_strict_difficulty_bank({'aqidah': qs}, {'aqidah': 1})
        self.assertTrue(
            any('shallow/copy-answer lesson' in e for e in errs),
            f"Expected shallow lesson error, got: {errs}",
        )


if __name__ == '__main__':
    unittest.main()
