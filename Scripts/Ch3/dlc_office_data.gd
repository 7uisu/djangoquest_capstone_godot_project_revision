# dlc_office_data.gd — Sequential DLC Learning Modules, PR Reviews, Traceback Drills & Promotion Exam
extends RefCounted
class_name DlcOfficeData

const MODULES := [
	{
		"id": "mod_1",
		"order": 1,
		"title": "Module 1: QuerySet Performance",
		"subtitle": "select_related() & prefetch_related()",
		"mentor_npc": "NPCKennaLouisaArizobal",
		"mentor_name": "Kenna Louisa Arizobal",
		"floor_name": "2nd Floor (Backend)",
		"reward": 50,
		"slides": [
			"N+1 Query Problem:\nLooping over QuerySet results and accessing a ForeignKey fires 1 extra SQL query per row.",
			"select_related('fk'):\nPerforms a SQL JOIN for ForeignKey / OneToOneField so Django fetches everything in 1 query.",
			"prefetch_related('m2m'):\nRuns a separate batch query for ManyToMany / reverse ForeignKey and joins them in Python."
		],
		"challenge": {
			"id": "dlc_mod_1",
			"title": "Module 1 Check: Fix N+1 Student Query",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from .models import Student",
				"",
				"def list_students():",
				"    # TODO: Eager-load 'profile' using select_related",
				"    return "
			],
			"mission_steps": ["Return Student.objects.select_related('profile').all()"],
			"expected_answers": [
				"Student.objects.select_related('profile').all()",
				"Student.objects.select_related(\"profile\").all()",
				"Student.objects.select_related('profile')",
				"Student.objects.select_related(\"profile\")"
			],
			"correct_output": "PASS — 1 SQL JOIN executed instead of N+1 queries!",
			"error_output": "FAIL — Use Student.objects.select_related('profile').all().",
			"hints": ["Student.objects.select_related('profile').all()"],
			"source": "Django 6.1 Docs (select_related)"
		}
	},
	{
		"id": "mod_2",
		"order": 2,
		"title": "Module 2: DRF Serializers & Validation",
		"subtitle": "ModelSerializer & validate_<field>",
		"mentor_npc": "NPCAbelAbendano",
		"mentor_name": "Abel Abendaño",
		"floor_name": "2nd Floor",
		"reward": 75,
		"slides": [
			"ModelSerializer:\nAutomatically builds serializer fields and .create()/.update() from a Django Model.",
			"Field Validation:\nDefine validate_<field>(self, value) on a serializer to reject invalid input with HTTP 400.",
			"Always raise serializers.ValidationError('message') when a rule fails, and return value when valid."
		],
		"challenge": {
			"id": "dlc_mod_2",
			"title": "Module 2 Check: Validate Positive Score",
			"topic": "python",
			"type": "free_type",
			"file_name": "serializers.py",
			"code_lines": [
				"from rest_framework import serializers",
				"",
				"class ScoreSerializer(serializers.ModelSerializer):",
				"    def validate_points(self, value):",
				"        if value < 0:",
				"            # TODO: Raise serializers.ValidationError('Invalid points')",
				"            ",
				"        return value"
			],
			"mission_steps": ["Raise serializers.ValidationError('Invalid points')"],
			"expected_answers": [
				"raise serializers.ValidationError('Invalid points')",
				"raise serializers.ValidationError(\"Invalid points\")"
			],
			"correct_output": "PASS — Negative payloads rejected with 400 Bad Request.",
			"error_output": "FAIL — Use raise serializers.ValidationError('Invalid points').",
			"hints": ["raise serializers.ValidationError('Invalid points')"],
			"source": "DRF Docs (Serializer Validation)"
		}
	},
	{
		"id": "mod_3",
		"order": 3,
		"title": "Module 3: DRF ViewSets & Permissions",
		"subtitle": "IsAuthenticated & BasePermission",
		"mentor_npc": "NPCKennaLouisaArizobal",
		"mentor_name": "Kenna Louisa Arizobal",
		"floor_name": "2nd Floor (Backend)",
		"reward": 100,
		"slides": [
			"ViewSet Access Control:\nNever leave internal API endpoints open without permission_classes.",
			"IsAuthenticated:\nBlocks anonymous callers with 401/403 while allowing signed-in users.",
			"Object Permissions:\nOverride has_object_permission(self, request, view, obj) to verify obj.owner == request.user."
		],
		"challenge": {
			"id": "dlc_mod_3",
			"title": "Module 3 Check: Enforce Owner Permission",
			"topic": "python",
			"type": "free_type",
			"file_name": "permissions.py",
			"code_lines": [
				"from rest_framework.permissions import BasePermission",
				"",
				"class IsRecordOwner(BasePermission):",
				"    def has_object_permission(self, request, view, obj):",
				"        # TODO: Return True only if obj.owner == request.user",
				"        return "
			],
			"mission_steps": ["Return obj.owner == request.user"],
			"expected_answers": [
				"obj.owner == request.user",
				"return obj.owner == request.user"
			],
			"correct_output": "PASS — Non-owners blocked with 403 Forbidden.",
			"error_output": "FAIL — Return obj.owner == request.user.",
			"hints": ["obj.owner == request.user"],
			"source": "DRF Docs (Custom Permissions)"
		}
	},
	{
		"id": "mod_4",
		"order": 4,
		"title": "Module 4: Atomic Transactions & Q",
		"subtitle": "transaction.atomic() & Q() Lookups",
		"mentor_npc": "NPCDivinoCinaon",
		"mentor_name": "Divino Cinaon",
		"floor_name": "3rd Floor",
		"reward": 125,
		"slides": [
			"Partial Writes:\nUpdating two balances without a transaction risks corrupting data if a crash happens mid-way.",
			"with transaction.atomic():\nWraps DB writes in one atomic SQL transaction — all succeed or all roll back.",
			"Q Objects:\nCombine OR conditions cleanly using Q(a=1) | Q(b=2)."
		],
		"challenge": {
			"id": "dlc_mod_4",
			"title": "Module 4 Check: Wrap Payout in Atomic Block",
			"topic": "python",
			"type": "free_type",
			"file_name": "services.py",
			"code_lines": [
				"from django.db import transaction",
				"",
				"def award_bonus(dev, pool, amount):",
				"    # TODO: Open transaction.atomic() block",
				"    with ",
				"        pool.balance -= amount",
				"        dev.credits += amount"
			],
			"mission_steps": ["Write transaction.atomic():"],
			"expected_answers": [
				"transaction.atomic():",
				"with transaction.atomic():"
			],
			"correct_output": "PASS — Balance updates wrapped in ACID transaction.",
			"error_output": "FAIL — Use transaction.atomic():.",
			"hints": ["transaction.atomic():"],
			"source": "Django 6.1 Docs (Transactions)"
		}
	},
	{
		"id": "mod_5",
		"order": 5,
		"title": "Module 5: Production Security & Deploy",
		"subtitle": ".env Secrets, DEBUG & Migrations",
		"mentor_npc": "NPCJuliaRoa",
		"mentor_name": "Julia Roa",
		"floor_name": "3rd Floor",
		"reward": 200,
		"slides": [
			"Never Hardcode Secrets:\nLoad SECRET_KEY and DB passwords via os.environ.get() in settings.py.",
			"Production Flags:\nAlways set DEBUG = False and configure ALLOWED_HOSTS before deploying.",
			"Release Runbook:\nAlways run python manage.py migrate before starting production workers."
		],
		"challenge": {
			"id": "dlc_mod_5",
			"title": "Module 5 Check: Load SECRET_KEY from Env",
			"topic": "python",
			"type": "free_type",
			"file_name": "settings.py",
			"code_lines": [
				"import os",
				"",
				"# TODO: Read DJANGO_SECRET_KEY from os.environ.get()",
				"SECRET_KEY = "
			],
			"mission_steps": ["Use os.environ.get('DJANGO_SECRET_KEY')"],
			"expected_answers": [
				"os.environ.get('DJANGO_SECRET_KEY')",
				"os.environ.get(\"DJANGO_SECRET_KEY\")"
			],
			"correct_output": "PASS — Backend Mastery achieved! Production secrets secured.",
			"error_output": "FAIL — Use os.environ.get('DJANGO_SECRET_KEY').",
			"hints": ["os.environ.get('DJANGO_SECRET_KEY')"],
			"source": "Django 6.1 Docs (Deployment Checklist)"
		}
	}
]

const PR_REVIEWS := [
	{
		"pr_number": 88,
		"pr_title": "feat(api): Expose staff payroll summary endpoint",
		"author_name": "Luka Neri",
		"author_role": "Junior Frontend/API Dev",
		"branch_target": "main ← feat/payroll-summary",
		"description": "Adds a quick API endpoint returning staff payroll totals. Marked ready for merge.",
		"checklist": ["[x] Endpoint returns JSON 200", "[ ] Added permission_classes = [IsAuthenticated]"],
		"diff_content": "diff --git a/portal/views.py b/portal/views.py\n+class PayrollViewSet(ModelViewSet):\n+    queryset = Payroll.objects.all()\n+    permission_classes = []  # TODO later",
		"should_approve": false,
		"feedback_pass": "Great catch! Leaving permission_classes = [] exposes payroll to anonymous users. (+30 Credits)",
		"feedback_fail": "Oops! Look at the diff: permission_classes = [] lets anyone read payroll data. You should Request Changes!"
	},
	{
		"pr_number": 91,
		"pr_title": "perf(roster): Eager-load classroom on student list",
		"author_name": "Luka Neri",
		"author_role": "Junior Dev",
		"branch_target": "main ← perf/roster-join",
		"description": "Replaces per-row ForeignKey lookup with select_related('classroom') and preserves IsAuthenticated.",
		"checklist": ["[x] Uses select_related('classroom')", "[x] Keeps IsAuthenticated permission", "[x] Unit tests pass"],
		"diff_content": "diff --git a/portal/views.py b/portal/views.py\n+class RosterViewSet(ModelViewSet):\n+    permission_classes = [IsAuthenticated]\n+    queryset = Student.objects.select_related('classroom').all()",
		"should_approve": true,
		"feedback_pass": "Clean PR! Uses select_related('classroom') and keeps IsAuthenticated. Approved! (+30 Credits)",
		"feedback_fail": "Wait — this PR actually fixes the N+1 query cleanly and keeps IsAuthenticated! It's safe to Approve."
	}
]

const TRACEBACK_WARMUPS := [
	{
		"prompt": "QA Traceback:\n`django.db.utils.OperationalError: no such column: portal_student.badge_tier`\nWhat fixes this?",
		"choices": [
			"Run python manage.py migrate",
			"Set DEBUG = False in settings.py",
			"Delete views.py"
		],
		"correct": 0,
		"explain": "Missing column errors mean model migrations haven't been applied with manage.py migrate!"
	},
	{
		"prompt": "QA Traceback:\n`django.urls.exceptions.NoReverseMatch: Reverse for 'student_detail' not found.`\nWhat is wrong?",
		"choices": [
			"Missing name='student_detail' in urls.py path()",
			"Missing select_related() in models.py",
			"SECRET_KEY is too short"
		],
		"correct": 0,
		"explain": "NoReverseMatch means the URL pattern is missing or doesn't have matching name='student_detail'."
	}
]

const PROMOTION_EXAM := [
	{
		"prompt": "Promotion Defense 1/3:\nWhich QuerySet method eliminates N+1 queries on a ForeignKey using a SQL JOIN?",
		"choices": ["select_related()", "only()", "values_list()"],
		"correct": 0
	},
	{
		"prompt": "Promotion Defense 2/3:\nHow do you guarantee two database balance updates roll back together if one fails?",
		"choices": ["with transaction.atomic():", "cache.clear()", "collectstatic"],
		"correct": 0
	},
	{
		"prompt": "Promotion Defense 3/3:\nWhere should DJANGO_SECRET_KEY live in production?",
		"choices": ["Environment variable (os.environ.get)", "Hardcoded in settings.py", "Inside README.md"],
		"correct": 0
	}
]

static func is_module_unlocked(mod_id: String, cleared: Array) -> bool:
	for i in range(MODULES.size()):
		if str(MODULES[i]["id"]) == mod_id:
			if i == 0:
				return true
			var prev_id := str(MODULES[i - 1]["id"])
			return cleared.has(prev_id)
	return false

static func get_modules_for_npc(npc_name: String) -> Array:
	var out: Array = []
	for m in MODULES:
		if str(m["mentor_npc"]) == npc_name:
			out.append(m)
	return out
