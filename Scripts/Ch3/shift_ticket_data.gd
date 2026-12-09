# shift_ticket_data.gd — Easy / Medium / Hard Django-only Shift tasks & recurring floor incidents
extends RefCounted
class_name ShiftTicketData

const GetHubTicketScript := preload("res://Scripts/Interactables/gethub_ticket.gd")

const DIFFICULTY_CONFIG := {
	"easy": {"label": "EASY", "quota": 4, "ticket_count": 2, "base_per_task": 25, "clear_bonus": 20},
	"medium": {"label": "MED", "quota": 5, "ticket_count": 3, "base_per_task": 45, "clear_bonus": 50},
	"hard": {"label": "HARD", "quota": 6, "ticket_count": 3, "base_per_task": 65, "clear_bonus": 90}
}

const EASY_TICKETS := [
	{
		"id": "easy_filter_active",
		"title": "Filter Active Students",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Student",
			"",
			"def get_active_students():",
			"    # TODO: Return students where is_active=True",
			"    return "
		],
		"mission_steps": [
			"Return Student.objects.filter(is_active=True)",
			"Why: .filter() narrows the QuerySet in SQL before loading rows."
		],
		"expected_answers": [
			"Student.objects.filter(is_active=True)",
			"Student.objects.filter(is_active=True).all()"
		],
		"correct_output": "200 OK — Returned active students only.",
		"error_output": "QueryError: Use Student.objects.filter(is_active=True).",
		"hints": ["Student.objects.filter(is_active=True)"],
		"source": "Django 6.1 Docs (QuerySets) | https://docs.djangoproject.com/en/6.1/topics/db/queries/"
	},
	{
		"id": "easy_url_path",
		"title": "Register Portal Home URL",
		"topic": "python",
		"type": "free_type",
		"file_name": "urls.py",
		"code_lines": [
			"from django.urls import path",
			"from . import views",
			"",
			"urlpatterns = [",
			"    # TODO: Map 'dashboard/' to views.dashboard with name='dashboard'",
			"    ",
			"]"
		],
		"mission_steps": [
			"Add path('dashboard/', views.dashboard, name='dashboard'),",
			"Why: Named URL patterns let templates and redirects reverse routes safely."
		],
		"expected_answers": [
			"path('dashboard/', views.dashboard, name='dashboard'),",
			"path(\"dashboard/\", views.dashboard, name=\"dashboard\"),",
			"path('dashboard/', views.dashboard, name='dashboard')"
		],
		"correct_output": "URLCheck OK — /dashboard/ resolves to views.dashboard.",
		"error_output": "NoReverseMatch: Map 'dashboard/' to views.dashboard with name='dashboard'.",
		"hints": ["path('dashboard/', views.dashboard, name='dashboard'),"],
		"source": "Django 6.1 Docs (URL dispatcher) | https://docs.djangoproject.com/en/6.1/topics/http/urls/"
	},
	{
		"id": "easy_render_template",
		"title": "Render Dashboard Template",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from django.shortcuts import render",
			"",
			"def dashboard(request):",
			"    context = {'title': 'DJQ Portal'}",
			"    # TODO: Render 'portal/dashboard.html' with context",
			"    return "
		],
		"mission_steps": [
			"Use render(request, 'portal/dashboard.html', context)",
			"Why: render() combines a template and context dictionary into an HttpResponse."
		],
		"expected_answers": [
			"render(request, 'portal/dashboard.html', context)",
			"render(request, \"portal/dashboard.html\", context)"
		],
		"correct_output": "200 OK — Rendered portal/dashboard.html.",
		"error_output": "ViewError: Return render(request, 'portal/dashboard.html', context).",
		"hints": ["render(request, 'portal/dashboard.html', context)"],
		"source": "Django 6.1 Docs (Shortcuts) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#render"
	},
	{
		"id": "easy_model_str",
		"title": "Fix Course __str__ Display",
		"topic": "python",
		"type": "free_type",
		"file_name": "models.py",
		"code_lines": [
			"from django.db import models",
			"",
			"class Course(models.Model):",
			"    code = models.CharField(max_length=20)",
			"    def __str__(self):",
			"        # TODO: Return self.code",
			"        return "
		],
		"mission_steps": [
			"Return self.code",
			"Why: __str__() makes Django Admin and logs show readable object names."
		],
		"expected_answers": ["self.code"],
		"correct_output": "Admin display updated — shows course code cleanly.",
		"error_output": "DisplayError: Return self.code inside __str__.",
		"hints": ["self.code"],
		"source": "Django 6.1 Docs (Models) | https://docs.djangoproject.com/en/6.1/ref/models/instances/#str"
	},
	{
		"id": "easy_get_object_404",
		"title": "Return 404 for Missing Student",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from django.shortcuts import get_object_or_404",
			"from .models import Student",
			"",
			"def student_detail(request, pk):",
			"    # TODO: Fetch Student by pk or raise 404",
			"    student = "
		],
		"mission_steps": [
			"Use get_object_or_404(Student, pk=pk)",
			"Why: Prevents unhandled DoesNotExist 500 errors on invalid IDs."
		],
		"expected_answers": ["get_object_or_404(Student, pk=pk)"],
		"correct_output": "404 handled cleanly for missing primary keys.",
		"error_output": "ServerError: Use get_object_or_404(Student, pk=pk).",
		"hints": ["get_object_or_404(Student, pk=pk)"],
		"source": "Django 6.1 Docs (get_object_or_404) | https://docs.djangoproject.com/en/6.1/topics/http/shortcuts/#get-object-or-404"
	}
]

const MEDIUM_TICKETS := [
	{
		"id": "shift_nplus1",
		"title": "Fix N+1 Classroom Query",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Student",
			"",
			"def get_students_with_classrooms():",
			"    # TODO: Use select_related('profile__classroom') to avoid N+1 queries",
			"    return "
		],
		"mission_steps": [
			"Use select_related('profile__classroom') on Student.objects.",
			"Why: select_related() performs a SQL JOIN so Django fetches related data in one query."
		],
		"expected_answers": [
			"Student.objects.select_related('profile__classroom').all()",
			"Student.objects.select_related(\"profile__classroom\").all()",
			"Student.objects.select_related('profile__classroom')",
			"Student.objects.select_related(\"profile__classroom\")"
		],
		"correct_output": "200 OK — Query count dropped from 201 queries to 1 SQL JOIN!",
		"error_output": "PerformanceWarning: Still firing N+1 queries. Use Student.objects.select_related('profile__classroom').",
		"hints": ["Student.objects.select_related('profile__classroom').all()"],
		"source": "Django 6.1 Docs (select_related) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#select-related"
	},
	{
		"id": "shift_pagination",
		"title": "Enable DRF PageNumberPagination",
		"topic": "python",
		"type": "free_type",
		"file_name": "settings.py",
		"code_lines": [
			"REST_FRAMEWORK = {",
			"    # TODO: Set DEFAULT_PAGINATION_CLASS to PageNumberPagination",
			"    ",
			"    'PAGE_SIZE': 20",
			"}"
		],
		"mission_steps": [
			"Add 'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination',",
			"Why: Pagination prevents large endpoints from dumping thousands of rows in one response."
		],
		"expected_answers": [
			"'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination',",
			"\"DEFAULT_PAGINATION_CLASS\": \"rest_framework.pagination.PageNumberPagination\",",
			"'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination'"
		],
		"correct_output": "Pagination active — API now returns 20 records per page.",
		"error_output": "ConfigError: Set 'DEFAULT_PAGINATION_CLASS' to 'rest_framework.pagination.PageNumberPagination'.",
		"hints": ["'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination',"],
		"source": "Django REST Framework Docs (Pagination) | https://www.django-rest-framework.org/api-guide/pagination/"
	},
	{
		"id": "shift_permission",
		"title": "Lock Endpoint to Authenticated Users",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from rest_framework.viewsets import ModelViewSet",
			"from rest_framework.permissions import IsAuthenticated",
			"",
			"class ReportViewSet(ModelViewSet):",
			"    queryset = Report.objects.all()",
			"    # TODO: Require authenticated users only",
			"    "
		],
		"mission_steps": [
			"Set permission_classes = [IsAuthenticated]",
			"Why: Never leave internal school report endpoints open to anonymous requests."
		],
		"expected_answers": [
			"permission_classes = [IsAuthenticated]",
			"permission_classes=[IsAuthenticated]"
		],
		"correct_output": "401 Unauthorized returned to anonymous callers; authenticated staff allowed.",
		"error_output": "SecurityError: Set permission_classes = [IsAuthenticated].",
		"hints": ["permission_classes = [IsAuthenticated]"],
		"source": "Django REST Framework Docs (Permissions) | https://www.django-rest-framework.org/api-guide/permissions/"
	},
	{
		"id": "shift_env_secret",
		"title": "Move SECRET_KEY to Environment",
		"topic": "python",
		"type": "free_type",
		"file_name": "settings.py",
		"code_lines": [
			"import os",
			"",
			"# TODO: Read DJANGO_SECRET_KEY from os.environ.get()",
			"SECRET_KEY = "
		],
		"mission_steps": [
			"Use os.environ.get('DJANGO_SECRET_KEY')",
			"Why: Production secrets must live in environment variables, never hardcoded in git."
		],
		"expected_answers": [
			"os.environ.get('DJANGO_SECRET_KEY')",
			"os.environ.get(\"DJANGO_SECRET_KEY\")"
		],
		"correct_output": "Security check passed — SECRET_KEY loaded safely from environment.",
		"error_output": "AuditError: Use os.environ.get('DJANGO_SECRET_KEY').",
		"hints": ["os.environ.get('DJANGO_SECRET_KEY')"],
		"source": "Django 6.1 Docs (Deployment Checklist) | https://docs.djangoproject.com/en/6.1/howto/deployment/checklist/"
	},
	{
		"id": "shift_active_filter",
		"title": "Filter Active Enrollments (Newest First)",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Enrollment",
			"",
			"def get_active_enrollments():",
			"    # TODO: Filter is_active=True and order by '-created_at'",
			"    return "
		],
		"mission_steps": [
			"Chain .filter(is_active=True).order_by('-created_at')",
			"Why: Chaining ORM filters lets PostgreSQL filter and sort before sending rows to Python."
		],
		"expected_answers": [
			"Enrollment.objects.filter(is_active=True).order_by('-created_at')",
			"Enrollment.objects.filter(is_active=True).order_by(\"-created_at\")"
		],
		"correct_output": "200 OK — Active enrollments returned in descending chronological order.",
		"error_output": "QueryError: Use Enrollment.objects.filter(is_active=True).order_by('-created_at').",
		"hints": ["Enrollment.objects.filter(is_active=True).order_by('-created_at')"],
		"source": "Django 6.1 Docs (QuerySets) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/"
	}
]

const HARD_TICKETS := [
	{
		"id": "hard_prefetch_related",
		"title": "Optimize Many-to-Many Tags Query",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from .models import Ticket",
			"",
			"def list_tickets_with_tags():",
			"    # TODO: Prefetch 'tags' and select_related 'assignee' on Ticket.objects",
			"    return "
		],
		"mission_steps": [
			"Chain select_related('assignee') and prefetch_related('tags')",
			"Why: select_related handles ForeignKey JOINs; prefetch_related batches M2M queries."
		],
		"expected_answers": [
			"Ticket.objects.select_related('assignee').prefetch_related('tags').all()",
			"Ticket.objects.select_related('assignee').prefetch_related('tags')",
			"Ticket.objects.prefetch_related('tags').select_related('assignee').all()",
			"Ticket.objects.prefetch_related('tags').select_related('assignee')"
		],
		"correct_output": "200 OK — 150 queries reduced to 2!",
		"error_output": "PerfError: Combine select_related('assignee') and prefetch_related('tags').",
		"hints": ["Ticket.objects.select_related('assignee').prefetch_related('tags').all()"],
		"source": "Django 6.1 Docs (prefetch_related) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/#prefetch-related"
	},
	{
		"id": "hard_q_lookup",
		"title": "Build OR Search with Q Objects",
		"topic": "python",
		"type": "free_type",
		"file_name": "views.py",
		"code_lines": [
			"from django.db.models import Q",
			"from .models import Student",
			"",
			"def search_students(term):",
			"    # TODO: Filter where first_name__icontains=term OR email__icontains=term",
			"    return "
		],
		"mission_steps": [
			"Use Student.objects.filter(Q(first_name__icontains=term) | Q(email__icontains=term))",
			"Why: Q objects with | compile to SQL OR conditions safely."
		],
		"expected_answers": [
			"Student.objects.filter(Q(first_name__icontains=term) | Q(email__icontains=term))",
			"Student.objects.filter(Q(first_name__icontains=term)|Q(email__icontains=term))"
		],
		"correct_output": "200 OK — Search matches either first_name or email.",
		"error_output": "QueryError: Use Student.objects.filter(Q(first_name__icontains=term) | Q(email__icontains=term)).",
		"hints": ["Student.objects.filter(Q(first_name__icontains=term) | Q(email__icontains=term))"],
		"source": "Django 6.1 Docs (Q objects) | https://docs.djangoproject.com/en/6.1/topics/db/queries/#complex-lookups-with-q-objects"
	},
	{
		"id": "hard_atomic_tx",
		"title": "Wrap Credit Transfer in Atomic Transaction",
		"topic": "python",
		"type": "free_type",
		"file_name": "services.py",
		"code_lines": [
			"from django.db import transaction",
			"",
			"def transfer_credits(sender, receiver, amount):",
			"    # TODO: Open atomic transaction context manager",
			"    with ",
			"        sender.credits -= amount",
			"        receiver.credits += amount"
		],
		"mission_steps": [
			"Use transaction.atomic():",
			"Why: Guarantees both balance updates roll back together if an error occurs."
		],
		"expected_answers": [
			"transaction.atomic():",
			"with transaction.atomic():"
		],
		"correct_output": "ACID check passed — partial credit writes prevented.",
		"error_output": "IntegrityError: Wrap updates in transaction.atomic():.",
		"hints": ["transaction.atomic():"],
		"source": "Django 6.1 Docs (Transactions) | https://docs.djangoproject.com/en/6.1/topics/db/transactions/"
	},
	{
		"id": "hard_serializer_validate",
		"title": "Reject Negative Grade in Serializer",
		"topic": "python",
		"type": "free_type",
		"file_name": "serializers.py",
		"code_lines": [
			"from rest_framework import serializers",
			"",
			"class GradeSerializer(serializers.ModelSerializer):",
			"    def validate_score(self, value):",
			"        if value < 0:",
			"            # TODO: Raise serializers.ValidationError('Score cannot be negative')",
			"            ",
			"        return value"
		],
		"mission_steps": [
			"Raise serializers.ValidationError('Score cannot be negative')",
			"Why: Field-level validate_<field> hooks return clean 400 Bad Request errors."
		],
		"expected_answers": [
			"raise serializers.ValidationError('Score cannot be negative')",
			"raise serializers.ValidationError(\"Score cannot be negative\")"
		],
		"correct_output": "400 Bad Request returned cleanly on negative score.",
		"error_output": "ValidationError missing: raise serializers.ValidationError('Score cannot be negative').",
		"hints": ["raise serializers.ValidationError('Score cannot be negative')"],
		"source": "DRF Docs (Serializer Validation) | https://www.django-rest-framework.org/api-guide/serializers/#field-level-validation"
	},
	{
		"id": "hard_custom_perm",
		"title": "Enforce Owner-Only Object Permission",
		"topic": "python",
		"type": "free_type",
		"file_name": "permissions.py",
		"code_lines": [
			"from rest_framework.permissions import BasePermission",
			"",
			"class IsOwner(BasePermission):",
			"    def has_object_permission(self, request, view, obj):",
			"        # TODO: Return True only when obj.owner == request.user",
			"        return "
		],
		"mission_steps": [
			"Return obj.owner == request.user",
			"Why: Prevents IDOR bugs where users edit records owned by someone else."
		],
		"expected_answers": [
			"obj.owner == request.user",
			"return obj.owner == request.user"
		],
		"correct_output": "403 Forbidden returned for non-owners.",
		"error_output": "SecurityError: Return obj.owner == request.user.",
		"hints": ["obj.owner == request.user"],
		"source": "DRF Docs (Custom Permissions) | https://www.django-rest-framework.org/api-guide/permissions/#custom-permissions"
	}
]

const FIELD_INCIDENTS := [
	{
		"floor": 1,
		"floor_name": "Ground Floor",
		"target_node": "NPCMarioEllanCruz",
		"npc_name": "Mario Ellan Cruz",
		"mission_text": "Help Mario Ellan Cruz (Ground Floor)",
		"alert_text": "SLACK (Floor 1): Mario says the Client Kiosk is timing out!",
		"dialogue": [
			{"name": "Mario Ellan Cruz", "text": "Hey! The client demo kiosk on Ground Floor is freezing up whenever it loads student names!"},
			{"name": "Mario Ellan Cruz", "text": "Can you add select_related('student') to the kiosk query right now?"}
		],
		"challenge": {
			"id": "shift_field_f1_kiosk",
			"title": "HOTFIX: Fix Client Kiosk Timeout",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from .models import Enrollment",
				"",
				"def kiosk_roster():",
				"    # HOTFIX: Eager-load 'student' using select_related",
				"    return "
			],
			"mission_steps": ["Use Enrollment.objects.select_related('student').all()"],
			"expected_answers": [
				"Enrollment.objects.select_related('student').all()",
				"Enrollment.objects.select_related(\"student\").all()",
				"Enrollment.objects.select_related('student')",
				"Enrollment.objects.select_related(\"student\")"
			],
			"correct_output": "HOTFIX DEPLOYED — Kiosk response time dropped from 4.2s to 38ms!",
			"error_output": "TimeoutError: Use Enrollment.objects.select_related('student').all().",
			"hints": ["Enrollment.objects.select_related('student').all()"],
			"source": "Django 6.1 Docs (select_related)"
		}
	},
	{
		"floor": 2,
		"floor_name": "2nd Floor",
		"target_node": "NPCKennaLouisaArizobal",
		"npc_name": "Kenna Louisa Arizobal",
		"mission_text": "Help Kenna Louisa Arizobal (2nd Floor)",
		"alert_text": "SLACK (Floor 2): Kenna hit a NameError in views.py!",
		"dialogue": [
			{"name": "Kenna Louisa Arizobal", "text": "Uh oh — I resolved a merge conflict on Floor 2 and accidentally deleted the StudentRosterSerializer import!"},
			{"name": "Kenna Louisa Arizobal", "text": "Staging is throwing NameError on every roster request. Help me restore that import!"}
		],
		"challenge": {
			"id": "shift_field_f2_import",
			"title": "HOTFIX: Restore Serializer Import",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from rest_framework.decorators import api_view",
				"from rest_framework.response import Response",
				"# HOTFIX: Import StudentRosterSerializer from .serializers",
				""
			],
			"mission_steps": ["Write: from .serializers import StudentRosterSerializer"],
			"expected_answers": ["from .serializers import StudentRosterSerializer"],
			"correct_output": "HOTFIX DEPLOYED — Staging roster endpoint back to 200 OK!",
			"error_output": "NameError: StudentRosterSerializer is not defined.",
			"hints": ["from .serializers import StudentRosterSerializer"],
			"source": "Python Module Imports"
		}
	},
	{
		"floor": 3,
		"floor_name": "3rd Floor",
		"target_node": "ServerRackInteractable",
		"npc_name": "Server Rack Console",
		"mission_text": "Fix Server Rack (3rd Floor)",
		"alert_text": "SLACK (Floor 3): Server Rack throwing HTTP 500 — unapplied migrations!",
		"dialogue": [
			{"name": "Divino Cinaon", "text": "Floor 3 staging rack is throwing ProgrammingError: column does not exist!"},
			{"name": "Divino Cinaon", "text": "Hit the Server Rack console and apply pending Django migrations!"}
		],
		"challenge": {
			"id": "shift_field_f3_migrate",
			"title": "HOTFIX: Apply Pending Migrations",
			"topic": "python",
			"type": "terminal",
			"file_name": "terminal.py",
			"code_lines": [
				"# ProgrammingError: relation/column does not exist",
				"# Apply pending Django migrations now:"
			],
			"mission_steps": ["Run python manage.py migrate"],
			"expected_answers": [
				"python manage.py migrate",
				"python3 manage.py migrate",
				"py manage.py migrate"
			],
			"correct_output": "Applying portal.0004_auto... OK\nServer status: 200 OK — HTTP 500 cleared!",
			"error_output": "OperationalError: Migrations still unapplied. Run python manage.py migrate.",
			"hints": ["python manage.py migrate"],
			"source": "Django 6.1 Docs (Migrations)"
		}
	},
	{
		"floor": 3,
		"floor_name": "3rd Floor",
		"target_node": "ServerRackInteractable",
		"npc_name": "Server Rack Console",
		"mission_text": "Restart & Check Server Rack (3rd Floor)",
		"alert_text": "SLACK (Floor 3): Server Rack failed Django deploy check!",
		"dialogue": [
			{"name": "Divino Cinaon", "text": "The Server Rack on Floor 3 is flagging a deployment configuration warning again!"},
			{"name": "Divino Cinaon", "text": "Run Django's system check on the Server Rack console."}
		],
		"challenge": {
			"id": "shift_field_f3_check",
			"title": "HOTFIX: Run Django System Check",
			"topic": "python",
			"type": "terminal",
			"file_name": "terminal.py",
			"code_lines": [
				"# Staging rack flagged a config issue",
				"# Run Django's built-in check command:"
			],
			"mission_steps": ["Run python manage.py check"],
			"expected_answers": [
				"python manage.py check",
				"python3 manage.py check",
				"py manage.py check"
			],
			"correct_output": "System check identified no issues (0 silenced).\nServer Rack healthy!",
			"error_output": "CheckError: Run python manage.py check.",
			"hints": ["python manage.py check"],
			"source": "Django 6.1 Docs (manage.py check)"
		}
	},
	{
		"floor": 1,
		"floor_name": "Ground Floor",
		"target_node": "NPCMarioEllanCruz",
		"npc_name": "Mario Ellan Cruz",
		"mission_text": "Help Mario Ellan Cruz (Ground Floor)",
		"alert_text": "SLACK (Floor 1): Mario reports duplicate kiosk check-ins!",
		"dialogue": [
			{"name": "Mario Ellan Cruz", "text": "Ground Floor check-in is showing inactive students again!"},
			{"name": "Mario Ellan Cruz", "text": "Can you filter Student.objects by is_active=True?"}
		],
		"challenge": {
			"id": "shift_field_f1_active",
			"title": "HOTFIX: Filter Active Kiosk Check-ins",
			"topic": "python",
			"type": "free_type",
			"file_name": "views.py",
			"code_lines": [
				"from .models import Student",
				"",
				"def kiosk_active_students():",
				"    # HOTFIX: Filter active students only",
				"    return "
			],
			"mission_steps": ["Use Student.objects.filter(is_active=True)"],
			"expected_answers": [
				"Student.objects.filter(is_active=True)",
				"Student.objects.filter(is_active=True).all()"
			],
			"correct_output": "HOTFIX DEPLOYED — Inactive check-ins filtered out!",
			"error_output": "QueryError: Use Student.objects.filter(is_active=True).",
			"hints": ["Student.objects.filter(is_active=True)"],
			"source": "Django 6.1 Docs (QuerySets)"
		}
	}
]

static func get_difficulty_config(difficulty: String) -> Dictionary:
	return DIFFICULTY_CONFIG.get(difficulty, DIFFICULTY_CONFIG["medium"]).duplicate(true)

static func _pool_for_difficulty(difficulty: String, day: int) -> Array:
	var pool: Array = []
	match difficulty:
		"easy":
			pool = EASY_TICKETS.duplicate(true)
		"hard":
			pool = HARD_TICKETS.duplicate(true) + MEDIUM_TICKETS.slice(0, 2)
		_:
			pool = MEDIUM_TICKETS.duplicate(true) + EASY_TICKETS.slice(0, 2)
	var offset := maxi(0, day - 1) % maxi(1, pool.size())
	var rotated: Array = []
	for i in range(pool.size()):
		rotated.append(pool[(i + offset) % pool.size()])
	return rotated

static func build_gethub_tickets_for_difficulty(difficulty: String, day: int, ticket_count: int, done_count: int = 0) -> Array[Resource]:
	var pool := _pool_for_difficulty(difficulty, day)
	var batch: Array[Resource] = []
	var base_issue := 200 + maxi(0, day - 1) * 5
	var reporters := [
		["Celestina Balon", "QA Lead", "High"],
		["Kenna Louisa Arizobal", "Senior Backend Dev", "High"],
		["Mario Ellan Cruz", "Tech Lead", "Normal"],
		["Divino Cinaon", "DevOps Lead", "Critical"]
	]
	for slot in range(ticket_count):
		var raw: Dictionary = pool[slot % pool.size()]
		var rep: Array = reporters[slot % reporters.size()]
		var ticket := GetHubTicketScript.new()
		ticket.issue_number = base_issue + slot + 1
		ticket.title = str(raw.get("title", "Django Ticket"))
		ticket.reporter_name = rep[0]
		ticket.reporter_role = rep[1]
		ticket.priority = rep[2]
		ticket.initial_status = "Closed" if slot < done_count else "Open"
		ticket.labels = PackedStringArray(["django", difficulty, "on-call", "day-%d" % day])
		var steps: Array = raw.get("mission_steps", [])
		ticket.description = str(steps[1]) if steps.size() > 1 else "Resolve this tracked Django production issue."
		ticket.reproduction_steps = PackedStringArray([
			"Open %s in the IDE." % str(raw.get("file_name", "views.py")),
			str(steps[0]) if steps.size() > 0 else "Apply the Django fix.",
			"Run checks and submit to QA."
		])
		ticket.acceptance_criteria = PackedStringArray([
			str(raw.get("correct_output", "All checks pass.")),
			"Submit to QA / Close Ticket in GetHub Issues."
		])
		ticket.attachment_heading = "On-Call Sprint (%s) · Day %d · %s" % [difficulty.to_upper(), day, str(raw.get("file_name", "views.py"))]
		ticket.attachment_caption = "Complete all %d tickets in this GetHub batch." % ticket_count
		ticket.challenge_title = str(raw.get("title", "Django Ticket"))
		ticket.challenge_topic = str(raw.get("topic", "python"))
		ticket.challenge_type = str(raw.get("type", "free_type"))
		ticket.challenge_output_type = "terminal"
		ticket.file_name = str(raw.get("file_name", "views.py"))
		ticket.starter_code = "\n".join(raw.get("code_lines", []))
		ticket.project_tree = {
			"djq_portal": {
				"manage.py": "",
				"portal": {
					"models.py": "",
					"views.py": "",
					"serializers.py": "",
					"permissions.py": "",
					"services.py": "",
					"urls.py": "",
					"settings.py": ""
				}
			}
		}
		var expected: Array = raw.get("expected_answers", [])
		ticket.expected_code = str(expected[0]) if not expected.is_empty() else ""
		ticket.extra_expected_answers = PackedStringArray(expected)
		ticket.source = str(raw.get("source", ""))
		var hints: Array = raw.get("hints", [])
		ticket.hint = str(hints[0]) if not hints.is_empty() else ""
		ticket.correct_output = str(raw.get("correct_output", ""))
		ticket.error_output = str(raw.get("error_output", ""))
		ticket.mission_steps = PackedStringArray(steps)
		batch.append(ticket)
	return batch

static func generate_shift_tasks(difficulty: String, day: int) -> Dictionary:
	var cfg := get_difficulty_config(difficulty)
	var quota: int = int(cfg["quota"])
	var ticket_count: int = int(cfg["ticket_count"])
	var tasks: Array = []

	# Build recurring "Among Us" sequence: Field Tasks + GetHub Ticket Batch + Repeat Field Task(s)
	var f1_a := FIELD_INCIDENTS[0].duplicate(true)
	f1_a["kind"] = "field"
	var f2 := FIELD_INCIDENTS[1].duplicate(true)
	f2["kind"] = "field"
	var f3_a := FIELD_INCIDENTS[2].duplicate(true)
	f3_a["kind"] = "field"
	var f3_b := FIELD_INCIDENTS[3].duplicate(true)
	f3_b["kind"] = "field"
	var f1_b := FIELD_INCIDENTS[4].duplicate(true)
	f1_b["kind"] = "field"

	var gethub_task := {
		"kind": "gethub_batch",
		"floor": 2,
		"floor_name": "2nd Floor (Backend)",
		"target_node": "BackendWorkstation",
		"npc_name": "Backend Desk (2nd Floor)",
		"difficulty": difficulty,
		"ticket_count": ticket_count,
		"mission_text": "Solve %d GetHub Tickets at Backend Desk" % ticket_count,
		"alert_text": "GETHUB: %d new %s Django tickets assigned to your 2nd Floor Backend Desk!" % [ticket_count, difficulty.to_upper()]
	}

	match difficulty:
		"easy":
			tasks = [f1_a, gethub_task, f3_a]
		"hard":
			tasks = [f1_a, f3_a, gethub_task, f3_b]
		_:
			tasks = [f1_a, gethub_task, f2]

	return {
		"difficulty": difficulty,
		"label": cfg["label"],
		"quota": quota,
		"base_per_task": cfg["base_per_task"],
		"clear_bonus": cfg["clear_bonus"],
		"tasks": tasks
	}
