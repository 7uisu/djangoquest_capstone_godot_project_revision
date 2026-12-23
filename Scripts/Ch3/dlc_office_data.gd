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
			"mission_steps": ["In [b]views.py[/b], complete [b]list_students()[/b] so it returns students with their profile loaded efficiently."],
			"interactive_steps": [
				{"id": "student_list_function", "title": "Locate the student list function", "description": "Keep the queryset inside the existing list_students() function.", "trigger": "code_contains", "validator_value": "def\\s+list_students\\s*\\(", "validator_file": "views.py", "hints": ["The starter file already contains the function to complete.", "The queryset should stay inside the function body.", "Use list_students() and keep its return statement indented under the function."]},
				{"id": "profile_join", "title": "Load each profile with the students", "description": "The list needs each student's related [b]profile[/b]. Update the queryset so those profiles are available efficiently with the student records.", "trigger": "code_contains", "validator_value": "select_related", "validator_file": "views.py", "hints": ["The repeated lookup is for each student's related profile.", "Django has a QuerySet method that joins a ForeignKey or OneToOne relation.", "Use select_related() with the profile relationship on Student.objects."]},
				{"id": "student_queryset_return", "title": "Return the optimized queryset", "description": "Return the [b]Student[/b] queryset from the function with the [b]profile[/b] relation loaded.", "trigger": "code_contains", "validator_value": "Student\\.objects", "validator_file": "views.py", "hints": ["Check that the query starts from the Student model.", "The optimized queryset must be the value returned by list_students().", "Confirm the return uses select_related for profile; appending all() is optional."]}
			],
			"expected_answers": [
				"Student.objects.select_related('profile').all()",
				"Student.objects.select_related(\"profile\").all()",
				"Student.objects.select_related('profile')",
				"Student.objects.select_related(\"profile\")"
			],
			"validation_mode": "server_ast",
			"solution_code": "from .models import Student\n\ndef list_students():\n    return Student.objects.select_related('profile').all()",
			"correct_output": "PASS — 1 SQL JOIN executed instead of N+1 queries!",
			"error_output": "FAIL — Use Student.objects.select_related('profile').all().",
			"hints": ["Opening a related profile for every student causes repeated database work.", "The profile relationship is single-valued, so a join can fetch it with the student records.", "Optimize the queryset returned by list_students() so each student's profile is loaded with the roster."],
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
				"            # TODO: Reject negative points using DRF validation",
				"            ",
				"        return value"
			],
			"mission_steps": ["Complete [b]validate_points()[/b] so negative values are rejected and valid values are returned."],
			"interactive_steps": [
				{"id": "score_serializer", "title": "Locate the serializer class", "description": "Keep the field validator inside [b]ScoreSerializer[/b].", "trigger": "code_contains", "validator_value": "class\\s+ScoreSerializer", "validator_file": "serializers.py", "hints": ["The starter file already provides the serializer class.", "Field validation methods belong to the serializer that owns the field.", "Use the existing ScoreSerializer class; don't define a second class."]},
				{"id": "points_validator", "title": "Use the field validation hook", "description": "Implement the method DRF calls to validate points.", "trigger": "code_contains", "validator_value": "def\\s+validate_points", "validator_file": "serializers.py", "hints": ["DRF names field validators using the field name.", "This method receives the value being checked.", "Define validate_points(self, value) as a method inside ScoreSerializer."]},
				{"id": "negative_guard", "title": "Reject negative values", "description": "Raise a serializer validation error from the negative-value branch.", "trigger": "code_contains", "validator_value": "serializers\\.ValidationError", "validator_file": "serializers.py", "hints": ["The rule should reject values below zero.", "A plain return or print does not make DRF reject invalid input.", "Inside the negative-value branch, raise serializers.ValidationError with the required message."]},
				{"id": "valid_return", "title": "Keep valid values", "description": "Return the value after the rejection guard so valid scores pass validation.", "trigger": "code_contains", "validator_value": "return\\s+value", "validator_file": "serializers.py", "hints": ["Values that do not enter the negative branch still need a result.", "The valid value should be returned at the method level, after the conditional.", "Indent return value to the same level as the if statement, not inside its body."]}
			],
			"expected_answers": [
				"raise serializers.ValidationError('Invalid points')",
				"raise serializers.ValidationError(\"Invalid points\")"
			],
			"validation_mode": "server_ast",
			"solution_code": "from rest_framework import serializers\n\nclass ScoreSerializer(serializers.ModelSerializer):\n    def validate_points(self, value):\n        if value < 0:\n            raise serializers.ValidationError('Invalid points')\n        return value",
			"correct_output": "PASS — Negative payloads rejected with 400 Bad Request.",
			"error_output": "serializers.py: Check the validator class, rejection branch, and return placement.",
			"hints": ["The field rule must reject scores below zero while allowing valid values through.", "DRF field validators signal invalid input with a serializer validation error.", "Add the rejection inside validate_points() and let the valid value continue through the serializer."],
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
				"        # TODO: Return True only when obj.owner == request.user",
				"        return "
			],
			"mission_steps": ["Complete the object permission method so each record is accessible only to its [b]owner[/b]."],
			"interactive_steps": [
				{"id": "owner_permission_class", "title": "Keep the object permission class", "description": "Use the existing [b]IsRecordOwner[/b] class and its [b]BasePermission[/b] parent.", "trigger": "code_contains", "validator_value": "class\\s+IsRecordOwner", "validator_file": "permissions.py", "hints": ["The starter file already defines a custom permission class.", "DRF custom object permissions inherit from a permission base class.", "Keep IsRecordOwner inheriting from BasePermission."]},
				{"id": "object_permission_method", "title": "Use the object-level hook", "description": "Make the access decision in [b]has_object_permission()[/b].", "trigger": "code_contains", "validator_value": "def\\s+has_object_permission", "validator_file": "permissions.py", "hints": ["This rule concerns ownership of one record at a time.", "DRF provides a hook specifically for checking an individual object.", "Implement has_object_permission(self, request, view, obj) inside IsRecordOwner."]},
				{"id": "owner_comparison", "title": "Compare the record owner", "description": "Allow access only when the record belongs to the user making the request.", "trigger": "code_contains", "validator_value": "obj\\.owner", "validator_file": "permissions.py", "hints": ["The object and the request both provide the values needed for this decision.", "Compare the object's owner with the user making the request.", "Use obj.owner and request.user in the method's returned Boolean comparison."]},
				{"id": "permission_return", "title": "Return the access decision", "description": "Return the allow-or-deny decision from [b]has_object_permission()[/b].", "trigger": "code_contains", "validator_value": "return", "validator_file": "permissions.py", "hints": ["DRF uses the method's Boolean result to grant or deny access.", "Make sure the ownership check is returned from the method, not just calculated.", "Return the owner-to-request-user comparison at the method's normal indentation level."]}
			],
			"expected_answers": [
				"obj.owner == request.user",
				"return obj.owner == request.user"
			],
			"validation_mode": "server_ast",
			"solution_code": "from rest_framework.permissions import BasePermission\n\nclass IsRecordOwner(BasePermission):\n    def has_object_permission(self, request, view, obj):\n        return obj.owner == request.user",
			"correct_output": "PASS — Non-owners blocked with 403 Forbidden.",
			"error_output": "permissions.py: Check the BasePermission class, object-level hook, and returned ownership decision.",
			"hints": ["This permission is evaluated for one record at a time.", "Compare the user making the request with the owner recorded on that object.", "Return that ownership decision from the object-permission hook so non-owners are denied."],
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
				"    # TODO: Group both balance updates into one all-or-nothing operation",
				"    with ",
				"        pool.balance -= amount",
				"        dev.credits += amount"
			],
			"replaceable_scaffold_lines": ["with"],
			"mission_steps": ["Complete [b]award_bonus()[/b] so both balance changes succeed together or are both rolled back."],
			"interactive_steps": [
				{"id": "award_bonus_function", "title": "Work in the payout function", "description": "Make the change in the existing [b]award_bonus()[/b] function.", "trigger": "code_contains", "validator_value": "def\\s+award_bonus", "validator_file": "services.py", "hints": ["The starter already contains a function for this payout.", "The transaction belongs around the two balance changes.", "Keep the existing award_bonus(dev, pool, amount) function and complete its body."]},
				{"id": "atomic_scope", "title": "Create one transaction scope", "description": "Make the pool debit and developer credit succeed or roll back together.", "trigger": "code_contains", "validator_value": "transaction\\.atomic", "validator_file": "services.py", "hints": ["A transaction makes a group of database writes commit or roll back together.", "Django provides a context manager for atomic database work.", "Use transaction.atomic() as the context manager inside award_bonus()."]},
				{"id": "balance_updates_in_scope", "title": "Keep both updates together", "description": "Keep both balance changes inside the same transaction boundary.", "trigger": "code_contains", "validator_value": "pool\\.balance|dev\\.credits", "validator_file": "services.py", "hints": ["There are two related balance changes in this payout.", "Neither update should run outside the all-or-nothing scope.", "Indent both existing balance updates inside the transaction context, preserving their operations."]}
			],
			"expected_answers": [
				"transaction.atomic():",
				"with transaction.atomic():"
			],
			"validation_mode": "server_ast",
			"solution_code": "from django.db import transaction\n\ndef award_bonus(dev, pool, amount):\n    with transaction.atomic():\n        pool.balance -= amount\n        dev.credits += amount",
			"correct_output": "PASS — Balance updates wrapped in ACID transaction.",
			"error_output": "services.py: Check that award_bonus() groups both balance updates inside one transaction scope.",
			"hints": ["The payout changes two balances that must stay consistent.", "A database transaction can treat both writes as one all-or-nothing operation.", "Place the existing debit and credit inside a single transaction scope in award_bonus()."],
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
			"mission_steps": ["In [b]settings.py[/b], complete SECRET_KEY so it reads the secret from the configured environment variable."],
			"interactive_steps": [
				{"id": "os_import", "title": "Keep the environment access import", "description": "Use the provided Python os import for environment access.", "trigger": "code_contains", "validator_value": "import\\s+os", "validator_file": "settings.py", "hints": ["The starter already includes an import used for operating-system values.", "Python exposes environment variables through its os module.", "Keep the top-level import os statement in settings.py."]},
				{"id": "secret_setting", "title": "Set Django's secret setting", "description": "Assign a value to the existing [b]SECRET_KEY[/b] setting.", "trigger": "code_contains", "validator_value": "SECRET_KEY\\s*=\\s*.+", "validator_file": "settings.py", "hints": ["Django reads the application secret from a setting named SECRET_KEY.", "The right-hand side should retrieve a configured environment value.", "Complete the top-level SECRET_KEY assignment by reading from the environment rather than typing a literal secret."]},
				{"id": "environment_variable", "title": "Read the configured environment variable", "description": "Use the configured [b]DJANGO_SECRET_KEY[/b] environment value for [b]SECRET_KEY[/b].", "trigger": "code_contains", "validator_value": "DJANGO_SECRET_KEY", "validator_file": "settings.py", "hints": ["The deployment environment provides the secret under a specific variable name.", "Use os.environ.get() to read that named value.", "Set SECRET_KEY = os.environ.get('DJANGO_SECRET_KEY'); double quotes are also valid."]}
			],
			"expected_answers": [
				"os.environ.get('DJANGO_SECRET_KEY')",
				"os.environ.get(\"DJANGO_SECRET_KEY\")"
			],
			"validation_mode": "server_ast",
			"solution_code": "import os\n\nSECRET_KEY = os.environ.get('DJANGO_SECRET_KEY')",
			"correct_output": "PASS — Backend Mastery achieved! Production secrets secured.",
			"error_output": "settings.py: Keep import os and set SECRET_KEY from the DJANGO_SECRET_KEY environment variable.",
			"hints": ["Production secrets should come from deployment configuration, not source code.", "The process environment exposes configured values to Django settings.", "Set SECRET_KEY from the DJANGO_SECRET_KEY value supplied to the running process."],
			"source": "Django 6.1 Docs (Deployment Checklist)"
		}
	}
]

const PR_REVIEWS := [
	{
		"id": "pr_88",
		"pr_number": 88,
		"pr_title": "feat(api): Expose staff payroll summary endpoint",
		"author_name": "Luka Neri",
		"author_role": "Junior Frontend/API Dev",
		"branch_target": "main ← feat/payroll-summary",
		"description": "Adds a quick API endpoint returning staff payroll totals. Marked ready for merge.",
		"checklist": ["[x] Endpoint returns JSON 200", "[ ] Access to payroll data is restricted to authorized users"],
		"review_steps": "Review the overview and checklist, inspect the diff for [b]access restrictions[/b], then choose a verdict and explain any requested change.",
		"review_hints": ["The checklist has one unchecked security requirement.", "Payroll totals are sensitive; ask whether the current access rule restricts who can call this endpoint.", "Inspect permission_classes in the diff and decide whether anonymous requests are blocked."],
		"diff_content": "diff --git a/portal/views.py b/portal/views.py\n+class PayrollViewSet(ModelViewSet):\n+    queryset = Payroll.objects.all()\n+    permission_classes = []  # TODO later",
		"should_approve": false,
		"feedback_pass": "Great catch! Leaving permission_classes = [] exposes payroll to anonymous users. (+30 Credits)",
		"feedback_fail": "Your review missed an access-control risk: this diff leaves payroll data available without an authentication requirement. Recheck the permission setting before submitting again."
	},
	{
		"id": "pr_91",
		"pr_number": 91,
		"pr_title": "perf(roster): Eager-load classroom on student list",
		"author_name": "Luka Neri",
		"author_role": "Junior Dev",
		"branch_target": "main ← perf/roster-join",
		"description": "Optimizes classroom data loading for the roster while retaining its existing access restriction. Changes are ready for review.",
		"checklist": ["[x] Avoids per-student classroom lookups", "[x] Keeps roster access restricted", "[x] Unit tests pass"],
		"review_steps": "Review the diff for [b]query performance[/b] and [b]authentication[/b], then choose a verdict and explain any requested change.",
		"review_hints": ["The diff changes how related classroom data is loaded.", "Look for both query efficiency and access control in the changed lines.", "Check whether select_related('classroom') is present and IsAuthenticated remains configured."],
		"diff_content": "diff --git a/portal/views.py b/portal/views.py\n class RosterViewSet(ModelViewSet):\n     permission_classes = [IsAuthenticated]\n-    queryset = Student.objects.all()\n+    queryset = Student.objects.select_related('classroom').all()",
		"should_approve": true,
		"feedback_pass": "Clean PR! Uses select_related('classroom') and keeps IsAuthenticated. Approved! (+30 Credits)",
		"feedback_fail": "Your requested changes may already be present. Recheck the related-object loading and authentication lines in the diff before submitting again."
	}
]

const TRACEBACK_WARMUPS := [
	{
		"id": "traceback_missing_column",
		"steps": "Steps: identify the exception type, connect it to the affected database/schema layer, then choose a repair action.",
		"prompt": "QA Traceback:\n[b]django.db.utils.OperationalError: no such column: portal_student.badge_tier[/b]\nWhat [b]schema repair[/b] should follow?",
		"hints": ["The error names a database column that the current table does not have.", "Compare the model schema with the database schema before changing application settings.", "After creating the migration for the missing field, apply pending migrations to the database."],
		"choices": [
			"Run python manage.py migrate",
			"Set DEBUG = False in settings.py",
			"Delete views.py"
		],
		"correct": 0,
		"explain": "The database schema is missing a model column, so apply the pending migration with manage.py migrate.",
		"feedback_fail": "This is a database-schema mismatch: the application expects a column that the table lacks. Review whether the schema changes have been applied."
	},
	{
		"id": "traceback_no_reverse_match",
		"steps": "Steps: identify which framework layer raised the exception, inspect the named URL, then choose the likely cause.",
		"prompt": "QA Traceback:\n[b]django.urls.exceptions.NoReverseMatch[/b]: Reverse for [b]'student_detail'[/b] not found.\nWhat is wrong?",
		"hints": ["The exception comes from Django's URL reversing system.", "The missing name is shown directly in the error message.", "Check the URL patterns for a route whose name matches the name being reversed."],
		"choices": [
			"Missing name='student_detail' in urls.py path()",
			"Missing select_related() in models.py",
			"SECRET_KEY is too short"
		],
		"correct": 0,
		"explain": "NoReverseMatch means no URL pattern can be reversed using the requested student_detail name.",
		"feedback_fail": "The traceback points to URL reversing: Django cannot find a matching named route. Check the URL name and where it is registered."
	}
]

const PROMOTION_EXAM := [
	{
		"id": "promotion_select_related",
		"steps": "Promotion Defense steps: read the Django scenario, use a hint if needed, choose the best practice, then review the feedback.",
		"prompt": "Promotion Defense 1/3:\nWhich QuerySet method eliminates N+1 queries on a [b]ForeignKey[/b] using a [b]SQL JOIN[/b]?",
		"hints": ["The relationship is single-valued, such as a ForeignKey.", "Look for a method that joins related rows in the original query.", "Think of the Django QuerySet optimization method used for ForeignKey and OneToOne relationships."],
		"choices": ["select_related()", "only()", "values_list()"],
		"correct": 0,
		"explain": "select_related() joins single-valued relationships in the SQL query, avoiding a separate lookup per row.",
		"feedback_fail": "This scenario is about joining a single-valued relationship to avoid a query for each object. Review Django's relationship-loading methods."
	},
	{
		"id": "promotion_atomic",
		"steps": "Promotion Defense steps: read the Django scenario, use a hint if needed, choose the best practice, then review the feedback.",
		"prompt": "Promotion Defense 2/3:\nHow do you make [b]both database balance updates[/b] succeed or roll back as [b]one operation[/b]?",
		"hints": ["The requirement is all-or-nothing behavior for multiple database writes.", "A database transaction groups changes into one unit.", "Use Django's transaction context manager around both balance updates."],
		"choices": ["with transaction.atomic():", "cache.clear()", "collectstatic"],
		"correct": 0,
		"explain": "transaction.atomic() commits the grouped database writes together or rolls them back together.",
		"feedback_fail": "The requirement is atomic database behavior: both writes should commit together or be rolled back together."
	},
	{
		"id": "promotion_secret_storage",
		"steps": "Promotion Defense steps: read the Django scenario, use a hint if needed, choose the best practice, then review the feedback.",
		"prompt": "Promotion Defense 3/3:\nWhere should [b]DJANGO_SECRET_KEY[/b] be configured for the production app?",
		"hints": ["Production credentials should not be committed with application source.", "Use deployment configuration to provide secret values to the running process.", "Python settings can retrieve the configured value from the process environment."],
		"choices": ["Environment variable (os.environ.get)", "Hardcoded in settings.py", "Inside README.md"],
		"correct": 0,
		"explain": "The environment supplies DJANGO_SECRET_KEY to the application without storing the secret in source control.",
		"feedback_fail": "The issue is protecting a production credential from source control. Review how deployment configuration provides secret values."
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
