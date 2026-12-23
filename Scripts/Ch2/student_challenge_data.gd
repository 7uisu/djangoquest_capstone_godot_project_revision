# student_challenge_data.gd — Question bank for the 5-student sequence per professor
# Students 1-4 = multiple-choice (4 options each, 5 questions per student)
# Student 5 = mini-boss (free_type / debug in the IDE)
# Students 2 & 4 are TIMED (rapid fire)
extends RefCounted
class_name StudentChallengeData

# ── Random student flavor names ──────────────────────────────────────────────
const STUDENT_NAMES := [
	"Alex (Struggling)", "Jamie (Caffeinated)", "Sam (Panicking)",
	"Riley (Confused)", "Jordan (Stressed)", "Casey (Cramming)",
	"Morgan (Sleepy)", "Taylor (Determined)", "Avery (Overthinking)",
	"Quinn (Lost)", "Drew (Frantic)", "Blake (Spacing Out)",
	"Charlie (Nervous)", "Skyler (Distracted)", "Reese (Blanking)",
]

# Returns 5 unique random names from the pool
static func get_random_names(count: int = 5) -> Array:
	var pool = STUDENT_NAMES.duplicate()
	pool.shuffle()
	return pool.slice(0, count)

# ── Challenge Retrieval ──────────────────────────────────────────────────────
# Returns Array of 5 student challenge sets for the given professor semester key
const STUDENT_SOURCES := {
	"y1s1": [
		"Django 6.1 Docs (Ch. 3.3.1, pp. 266-268) | https://developer.mozilla.org/en-US/docs/Web/HTTP/Overview",
		"Django 6.1 Docs (Ch. 2.5.3, pp. 47-48) | https://developer.mozilla.org/en-US/docs/Web/HTML/Element",
		"Django 6.1 Docs (Ch. 2.8.1, pp. 64-65) | https://www.w3schools.com/css/css_selectors.php",
		"Django 6.1 Docs (Ch. 2.8.1, pp. 64-65) | https://www.w3schools.com/css/css3_flexbox.php",
		"Django 6.1 Docs (Ch. 5.6.10, p. 958) | https://developer.mozilla.org/en-US/docs/Web/HTML/Viewport_meta_tag"
	],
	"y1s2": [
		"Python Module 1 (Lesson 1, pp. 9-14) | https://docs.python.org/3/tutorial/introduction.html",
		"Python Module 1 (Lesson 2, pp. 17-21) | https://docs.python.org/3/tutorial/controlflow.html",
		"Python Module 1 (Lesson 6, pp. 35-38) | https://docs.python.org/3/tutorial/classes.html",
		"Python Module 1 (Lesson 7, pp. 40-42) | https://requests.readthedocs.io/en/latest/",
		"Python Module 1 (Lesson 6, pp. 37-38) | https://docs.python.org/3/reference/datamodel.html#object.__init__"
	],
	"y2s1": [
		"Django 6.1 Docs (Ch. 2.2-2.3, pp. 14-20) | https://docs.djangoproject.com/en/6.1/intro/tutorial01/",
		"Django 6.1 Docs (Ch. 2.3.4 & 3.3.2, pp. 22-24, 286-295) | https://docs.djangoproject.com/en/6.1/topics/http/views/",
		"Django 6.1 Docs (Ch. 3.5, pp. 380-395) | https://docs.djangoproject.com/en/6.1/topics/templates/",
		"Django 6.1 Docs (Ch. 2.8.1, pp. 64-65) | https://docs.djangoproject.com/en/6.1/howto/static-files/",
		"Django 6.1 Docs (Ch. 2.3.4, pp. 22-24) | https://docs.djangoproject.com/en/6.1/topics/http/views/"
	],
	"y2s2": [
		"Django 6.1 Docs (Ch. 2.4.1 & 3.2.1, pp. 20-21, 107-121) | https://docs.djangoproject.com/en/6.1/topics/db/models/",
		"Django 6.1 Docs (Ch. 2.4.2 & 3.2.4, pp. 21-22, 165-170) | https://docs.djangoproject.com/en/6.1/topics/migrations/",
		"Django 6.1 Docs (Ch. 2.4.5 & 3.7, pp. 30-31, 450-460) | https://docs.djangoproject.com/en/6.1/ref/contrib/admin/",
		"Django 6.1 Docs (Ch. 3.2.2, pp. 138-145) | https://docs.djangoproject.com/en/6.1/ref/models/querysets/",
		"Django 6.1 Docs (Ch. 3.2.2, pp. 138-145) | https://docs.djangoproject.com/en/6.1/topics/db/queries/"
	],
	"y3s1": [
		"Django 6.1 Docs (Ch. 3.4 & 3.19.3, pp. 329-370, 744-750) | https://docs.djangoproject.com/en/6.1/topics/forms/",
		"Django 6.1 Docs (Ch. 3.4, pp. 329-365) | https://docs.djangoproject.com/en/6.1/topics/forms/",
		"Django 6.1 Docs (Ch. 3.19, pp. 744-750) | https://docs.djangoproject.com/en/6.1/topics/security/",
		"Django 6.1 Docs (Ch. 3.22 & 3.3.5, pp. 296-298, 772-780) | https://docs.djangoproject.com/en/6.1/ref/contrib/messages/",
		"Django 6.1 Docs (Ch. 3.19.3, pp. 744-746) | https://docs.djangoproject.com/en/6.1/ref/csrf/"
	],
	"y3s2": [
		"Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/",
		"Django 6.1 Docs (Ch. 3.6, pp. 414-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/",
		"Django 6.1 Docs (Ch. 3.10.1-3.10.2, pp. 541-575) | https://docs.djangoproject.com/en/6.1/topics/auth/passwords/",
		"Django 6.1 Docs (Ch. 3.6, pp. 414-440) | https://docs.djangoproject.com/en/6.1/topics/class-based-views/mixins/",
		"Django 6.1 Docs (Ch. 3.10.1, pp. 539-546) | https://docs.djangoproject.com/en/6.1/topics/auth/default/"
	],
	"y3mid": [
		"Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/serializers/",
		"Django 6.1 Docs (Ch. 3.3.1, pp. 266-285) | https://www.django-rest-framework.org/tutorial/quickstart/",
		"Django 6.1 Docs (Ch. 3.10 & 3.6.2, pp. 420-425, 539-546) | https://www.django-rest-framework.org/api-guide/viewsets/",
		"Django 6.1 Docs (Ch. 3.22, pp. 780-790) | https://www.django-rest-framework.org/api-guide/pagination/",
		"Django 6.1 Docs (Ch. 3.21, pp. 758-772) | https://www.django-rest-framework.org/api-guide/serializers/#modelserializer"
	]
}

static func get_challenges_for_professor(prof_key: String) -> Array:
	var sets: Array = []
	match prof_key:
		"y1s1": sets = _markup_challenges()
		"y1s2": sets = _syntax_challenges()
		"y2s1": sets = _view_challenges()
		"y2s2": sets = _query_challenges()
		"y3s1": sets = _token_challenges()
		"y3s2": sets = _auth_challenges()
		"y3mid": sets = _rest_challenges()
		_: return []
	var src_list: Array = STUDENT_SOURCES.get(prof_key, [])
	for s in sets:
		var idx: int = int(s.get("student_index", 0))
		var src: String = str(src_list[idx]) if idx >= 0 and idx < src_list.size() else ""
		var questions: Array = s.get("questions", [])
		for question_index in range(questions.size()):
			var q: Dictionary = questions[question_index]
			if not q.has("id"):
				q["id"] = "student_%s_%02d_%02d" % [prof_key, idx + 1, question_index + 1]
			if not src.is_empty() and not q.has("source"):
				q["source"] = src
			if str(q.get("type", "")) == "predict_output":
				q["interactive_steps"] = [{
					"title": "Reason through the question",
					"description": "Use the example and the concept in the prompt to choose and submit the best explanation.",
					"trigger": "run_executed",
					"validator_value": "success",
					"hints": [
						"Hint 1: Identify the exact concept or behavior the question asks about.",
						"Hint 2: Trace the shown example, or recall which part of the framework owns that responsibility.",
						"Hint 3: Eliminate choices that describe a different operation, value, or framework layer."
					]
				}]
				q["error_output"] = "Your choice does not match the prompt yet. Recheck the example and the concept being tested, then try this question again."
			elif str(q.get("type", "")) == "free_type":
				_apply_miniboss_guidance(q)
	return sets


static func _apply_miniboss_guidance(question: Dictionary) -> void:
	var challenge_id := str(question.get("id", ""))
	var expected := str(question.get("correct_answer", ""))
	if not expected.is_empty():
		question["expected_answers"] = [expected]
	match challenge_id:
		"markup_miniboss_meta":
			question["mission_steps"] = ["Make the document communicate its viewport dimensions to mobile browsers."]
			question["progressive_hints"] = ["Hint 1: Mobile browsers need a viewport instruction in the document head.", "Hint 2: The instruction uses a standard HTML metadata element and two settings.", "Hint 3: Set the viewport width to the device width and the initial scale to 1.0."]
			question["interactive_steps"] = [{"title": "Set the mobile viewport", "description": "Add the viewport metadata in the document head with the requested responsive behavior.", "trigger": "code_contains", "validator_value": "(?is)<head\\b[^>]*>[\\s\\S]*?<meta\\b(?=[^>]*name\\s*=\\s*['\\\"]viewport['\\\"])(?=[^>]*content\\s*=\\s*['\\\"]width=device-width,\\s*initial-scale=1\\.0['\\\"])[^>]*>[\\s\\S]*?</head>", "hints": ["Find the head section.", "The viewport is described with metadata.", "Set device width and a 1.0 initial scale."]}]
			question["error_output"] = "index.html: Add valid viewport metadata inside the document head, with device-width and initial-scale settings."
		"syntax_miniboss_init":
			question["mission_steps"] = ["In [b]student.py[/b], update the initializer so a [b]Student[/b] can receive a [b]name[/b] and store it on the instance."]
			question["progressive_hints"] = ["Hint 1: The initializer runs when a new Student object is created.", "Hint 2: Its parameters need to represent the current instance and the supplied name.", "Hint 3: In the method body, store that supplied value on the instance so later code can read it."]
			question["interactive_steps"] = [{"title": "Accept and store a name", "description": "Update the initializer signature and its indented body so the instance keeps the supplied name.", "trigger": "code_contains", "validator_value": "(?sm)^class\\s+Student\\s*:[\\s\\S]*?^[ \\t]+def\\s+__init__\\s*\\(\\s*self\\s*,\\s*name\\s*\\)\\s*:[\\s\\S]*?^[ \\t]+self\\.name\\s*=\\s*name\\s*$", "hints": ["Check the initializer's parameters.", "Use the conventional instance parameter and a name value.", "The assignment must be inside the initializer body."]}]
			question["error_output"] = "student.py: Check the initializer signature, the instance assignment, and their indentation. Keep the file focused on this class."
		"view_miniboss_request":
			question["mission_steps"] = ["Complete [b]views.py[/b]: make [b]my_view[/b] accept Django's request and return the rendered [b]home.html[/b] page."]
			question["progressive_hints"] = ["Hint 1: A Django view needs to turn the incoming request into a response.", "Hint 2: The provided Django helper can render an HTML template.", "Hint 3: The view needs a request parameter and must pass it with the home template to that helper."]
			question["interactive_steps"] = [{"title": "Complete the template view", "description": "Keep the complete views.py file valid: import the template helper, accept the request in my_view, and return the home template.", "trigger": "code_contains", "validator_value": "(?sm)^from\\s+django\\.shortcuts\\s+import\\s+render\\s*$[\\s\\S]*?^def\\s+my_view\\s*\\(\\s*request\\s*\\)\\s*:[\\s\\S]*?^[ \\t]+return\\s+render\\s*\\(\\s*request\\s*,\\s*['\\\"]home\\.html['\\\"]\\s*\\)\\s*$"}]
			question["error_output"] = "views.py: Check the render import, my_view request parameter, template response, and function indentation."
		"query_miniboss_filter":
			question["mission_steps"] = ["In [b]views.py[/b], use the imported [b]User model[/b] to retrieve the account with the requested username using a single-object lookup."]
			question["progressive_hints"] = ["Hint 1: The file needs the built-in authentication User model before it can query users.", "Hint 2: Django's manager has a lookup that returns one matching object and raises an error if none or multiple match.", "Hint 3: Query the username field for the requested account name, and keep the import and query as the complete file."]
			question["interactive_steps"] = [{"title": "Complete the user lookup", "description": "Keep the full views.py program valid: import User from Django's authentication models, then make one top-level lookup for the requested username.", "trigger": "code_contains", "validator_value": "(?sm)^from\\s+django\\.contrib\\.auth\\.models\\s+import\\s+User\\s*$[\\s\\S]*?^User\\.objects\\.get\\s*\\(\\s*username\\s*=\\s*['\\\"]admin['\\\"]\\s*\\)\\s*$"}]
			question["error_output"] = "views.py: Check that the User import is present and the complete file uses one top-level get() lookup for username='admin'."
		"token_miniboss_csrf":
			question["mission_steps"] = ["In [b]form.html[/b], keep one [b]POST[/b] form with its [b]title input[/b] and Save control, and place Django's CSRF protection inside the form before the input."]
			question["progressive_hints"] = ["Hint 1: Django requires a protection tag for state-changing POST forms.", "Hint 2: Preserve the supplied text input and Save button while adding the protection.", "Hint 3: Put the CSRF template tag inside the form before the text input, and keep the form's existing POST method."]
			question["interactive_steps"] = [{"title": "Complete the protected form", "description": "Validate the whole form.html file: keep one POST form, its text input and Save button, and add the CSRF tag in the correct order inside the form.", "trigger": "code_contains", "validator_value": "(?is)\\A\\s*<form\\b(?=[^>]*\\bmethod\\s*=\\s*(['\\\"])POST\\1)[^>]*>\\s*\\{%\\s*csrf_token\\s*%\\}\\s*<input\\b(?=[^>]*\\btype\\s*=\\s*(['\\\"])text\\2)(?=[^>]*\\bname\\s*=\\s*(['\\\"])title\\3)[^>]*>\\s*<button\\b(?=[^>]*\\btype\\s*=\\s*(['\\\"])submit\\4)[^>]*>\\s*Save\\s*</button\\s*>\\s*</form>\\s*\\Z"}]
			question["error_output"] = "form.html: Keep one complete POST form, add exactly one CSRF tag before the text input, and preserve the submit button."
		"auth_miniboss_login":
			question["mission_steps"] = ["Complete [b]views.py[/b]: in the [b]POST[/b] branch, read the submitted [b]username[/b] and [b]password[/b], then store the result of Django's credential check."]
			question["progressive_hints"] = ["Hint 1: Django's authentication helper checks credentials and returns a user or no match.", "Hint 2: Only handle submitted credentials in the POST branch; read both values from the request data.", "Hint 3: Call authenticate with the request and username/password keyword values, then assign its result to a variable."]
			question["interactive_steps"] = [{"title": "Complete the login check", "description": "Validate the whole views.py file: preserve the authentication imports and login_view(request), then read both POST values and assign the authenticate() result inside the POST branch.", "trigger": "code_contains", "validator_value": "(?sm)^from\\s+django\\.contrib\\.auth\\s+import\\s+authenticate\\s*,\\s*login\\s*$[\\s\\S]*?^def\\s+login_view\\s*\\(\\s*request\\s*\\)\\s*:[\\s\\S]*?^[ \\t]+if\\s+request\\.method\\s*==\\s*['\\\"]POST['\\\"]\\s*:[\\s\\S]*?^[ \\t]+username\\s*=\\s*request\\.POST\\[['\\\"]username['\\\"]\\][\\s\\S]*?^[ \\t]+password\\s*=\\s*request\\.POST\\[['\\\"]password['\\\"]\\][\\s\\S]*?^[ \\t]+user\\s*=\\s*authenticate\\s*\\(\\s*request\\s*,\\s*username\\s*=\\s*username\\s*,\\s*password\\s*=\\s*password\\s*\\)\\s*$"}]
			question["error_output"] = "views.py: Check the authenticate/login import, login_view request parameter, POST condition, both request.POST values, and the assigned authenticate() call."
		"rest_miniboss_serializer":
			question["mission_steps"] = ["In [b]serializers.py[/b], define [b]PostSerializer[/b] as a model-backed serializer.", "Use a nested [b]Meta[/b] class to connect [b]Post[/b] and expose [b]all model fields[/b]."]
			question["progressive_hints"] = ["Hint 1: A model-backed serializer can generate fields from a Django model.", "Hint 2: Put the model and field-selection policy in its nested metadata class.", "Hint 3: This task asks for every Post model field rather than a selected allowlist."]
			question["interactive_steps"] = [{"title": "Complete serializers.py", "description": "Submit the complete file with its dependencies and a correctly nested serializer definition.", "trigger": "run_executed", "validator_value": "success"}]
			question["error_output"] = "serializers.py: Check both imports, the PostSerializer declaration, nested Meta indentation, model setting, and complete-field setting."
	var complete_answers := {
		"markup_miniboss_meta": "<!DOCTYPE html>\n<html>\n<head>\n  <title>My Site</title>\n  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n</head>\n<body>\n  <h1>Welcome</h1>\n</body>\n</html>",
		"syntax_miniboss_init": "class Student:\n    def __init__(self, name):\n        self.name = name",
		"view_miniboss_request": "from django.shortcuts import render\n\ndef my_view(request):\n    return render(request, 'home.html')",
		"query_miniboss_filter": "from django.contrib.auth.models import User\n\nUser.objects.get(username='admin')",
		"token_miniboss_csrf": "<form method='POST'>\n  {% csrf_token %}\n  <input type='text' name='title'>\n  <button type='submit'>Save</button>\n</form>",
		"auth_miniboss_login": "from django.contrib.auth import authenticate, login\n\ndef login_view(request):\n    if request.method == 'POST':\n        username = request.POST['username']\n        password = request.POST['password']\n        user = authenticate(request, username=username, password=password)",
		"rest_miniboss_serializer": "from rest_framework import serializers\nfrom .models import Post\n\nclass PostSerializer(serializers.ModelSerializer):\n    class Meta:\n        model = Post\n        fields = '__all__'"
	}
	if complete_answers.has(challenge_id):
		question["correct_answer"] = complete_answers[challenge_id]
		question["expected_answers"] = [complete_answers[challenge_id]]
	if challenge_id in ["markup_miniboss_meta", "syntax_miniboss_init", "view_miniboss_request", "query_miniboss_filter", "token_miniboss_csrf", "auth_miniboss_login", "rest_miniboss_serializer"]:
		question["validation_mode"] = "server_ast"
		question["solution_code"] = complete_answers[challenge_id]
	for step: Dictionary in question.get("interactive_steps", []):
		step["hints"] = question.get("progressive_hints", []).duplicate()

# Credits awarded per student defeated (user will adjust later)
const CREDITS_PER_STUDENT := 50
const CREDITS_MINIBOSS := 100

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR MARKUP (Y1S1) — HTML, CSS, Web Basics
# ═══════════════════════════════════════════════════════════════════════════════
static func _markup_challenges() -> Array:
	return [
		# ── Student 1: Untimed — How the Web Works ──
		{
			"student_index": 0, "timed": false, "is_miniboss": false,
			"questions": [
				{
					"title": "How the Web Works",
					"type": "predict_output", "topic": "html",
					"file_name": "concepts.txt",
					"code_lines": ["# What does a web browser send to a server?"],
					"mission_steps": ["Identify the kind of [b]message[/b] a browser sends to a server."],
					"options": [
						{"text": "A. An HTTP Request", "correct": true},
						{"text": "B. A CSS Stylesheet", "correct": false},
						{"text": "C. A Python Script", "correct": false},
						{"text": "D. A Database Query", "correct": false},
					],
					"correct_output": "Correct! Browsers send HTTP Requests to servers.",
					"error_output": "Not quite — browsers communicate via HTTP.",
				},
				{
					"title": "Client vs Server",
					"type": "predict_output", "topic": "html",
					"file_name": "concepts.txt",
					"code_lines": ["# Which side renders the HTML for the user?"],
					"mission_steps": ["Identify which side [b]renders the HTML[/b] for the user."],
					"options": [
						{"text": "A. The Server", "correct": false},
						{"text": "B. The Client (Browser)", "correct": true},
						{"text": "C. The Database", "correct": false},
						{"text": "D. The Router", "correct": false},
					],
					"correct_output": "The browser (client) renders HTML!",
					"error_output": "The client-side browser renders HTML.",
				},
				{
					"title": "HTTP Status Codes",
					"type": "predict_output", "topic": "html",
					"file_name": "concepts.txt",
					"code_lines": ["# What does status code 404 mean?"],
					"mission_steps": ["Interpret what HTTP status code [b]404[/b] reports."],
					"options": [
						{"text": "A. Server Error", "correct": false},
						{"text": "B. Redirect", "correct": false},
						{"text": "C. Not Found", "correct": true},
						{"text": "D. Success", "correct": false},
					],
					"correct_output": "404 = Not Found!",
					"error_output": "404 means the page was not found.",
				},
				{
					"title": "URL Components",
					"type": "predict_output", "topic": "html",
					"file_name": "concepts.txt",
					"code_lines": ["# In 'https://example.com/about', what is '/about'?"],
					"mission_steps": ["Identify the URL component represented by [b]/about[/b]."],
					"options": [
						{"text": "A. The domain", "correct": false},
						{"text": "B. The protocol", "correct": false},
						{"text": "C. The path", "correct": true},
						{"text": "D. The port", "correct": false},
					],
					"correct_output": "/about is the path!",
					"error_output": "That part of the URL is the path.",
				},
				{
					"title": "HTTP Methods",
					"type": "predict_output", "topic": "html",
					"file_name": "concepts.txt",
					"code_lines": ["# Which HTTP method is used to retrieve a webpage?"],
					"mission_steps": ["Identify the HTTP method used to [b]retrieve[/b] a webpage."],
					"options": [
						{"text": "A. POST", "correct": false},
						{"text": "B. DELETE", "correct": false},
						{"text": "C. PUT", "correct": false},
						{"text": "D. GET", "correct": true},
					],
					"correct_output": "GET retrieves data!",
					"error_output": "GET is used to retrieve resources.",
				},
			]
		},
		# ── Student 2: TIMED — HTML Documents ──
		{
			"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false,
			"questions": [
				{
					"title": "Missing Tag",
					"type": "predict_output", "topic": "html",
					"file_name": "index.html", "timed": true, "time_limit": 45,
					"code_lines": ["<html>", "<body>", "  <h1>Title</h>", "</body>", "</html>"],
					"mission_steps": ["Inspect the [b]closing tag[/b] on line 3 and compare it with the opening tag."],
					"options": [
						{"text": "A. Should be </h1>", "correct": true},
						{"text": "B. Should be </h2>", "correct": false},
						{"text": "C. Missing src attribute", "correct": false},
						{"text": "D. Nothing is wrong", "correct": false},
					],
					"correct_output": "Correct! Closing tags must match.",
					"error_output": "The closing tag must match the opening tag.",
				},
				{
					"title": "Anchor Tag",
					"type": "predict_output", "topic": "html",
					"file_name": "index.html", "timed": true, "time_limit": 45,
					"code_lines": ["<a ___=\"https://google.com\">Click</a>"],
					"mission_steps": ["Identify the [b]attribute[/b] that supplies an anchor's link destination."],
					"options": [
						{"text": "A. src", "correct": false},
						{"text": "B. href", "correct": true},
						{"text": "C. link", "correct": false},
						{"text": "D. url", "correct": false},
					],
					"correct_output": "href is for hyperlinks!",
					"error_output": "Anchor tags use href for links.",
				},
				{
					"title": "Image Tag",
					"type": "predict_output", "topic": "html",
					"file_name": "index.html", "timed": true, "time_limit": 45,
					"code_lines": ["<img ___=\"photo.png\" alt=\"A photo\">"],
					"mission_steps": ["Identify the [b]attribute[/b] that tells the browser which image file to load."],
					"options": [
						{"text": "A. href", "correct": false},
						{"text": "B. link", "correct": false},
						{"text": "C. src", "correct": true},
						{"text": "D. file", "correct": false},
					],
					"correct_output": "src loads the image source!",
					"error_output": "Images use the src attribute.",
				},
				{
					"title": "Heading Hierarchy",
					"type": "predict_output", "topic": "html",
					"file_name": "index.html", "timed": true, "time_limit": 45,
					"code_lines": ["# Which is the LARGEST heading?"],
					"mission_steps": ["Choose the heading level used for the document's [b]largest heading[/b]."],
					"options": [
						{"text": "A. <h6>", "correct": false},
						{"text": "B. <h3>", "correct": false},
						{"text": "C. <h1>", "correct": true},
						{"text": "D. <h4>", "correct": false},
					],
					"correct_output": "<h1> is the largest heading!",
					"error_output": "h1 is the biggest, h6 is the smallest.",
				},
				{
					"title": "Paragraph Tag",
					"type": "predict_output", "topic": "html",
					"file_name": "index.html", "timed": true, "time_limit": 45,
					"code_lines": ["# Which tag creates a paragraph of text?"],
					"mission_steps": ["Identify the HTML element used for a [b]paragraph[/b] of text."],
					"options": [
						{"text": "A. <text>", "correct": false},
						{"text": "B. <para>", "correct": false},
						{"text": "C. <div>", "correct": false},
						{"text": "D. <p>", "correct": true},
					],
					"correct_output": "<p> creates paragraphs!",
					"error_output": "The paragraph tag is <p>.",
				},
			]
		},
		# ── Student 3: Untimed — CSS Basics ──
		{
			"student_index": 2, "timed": false, "is_miniboss": false,
			"questions": [
				{
					"title": "CSS Selectors",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css",
					"code_lines": ["# How do you select an element with class='header'?"],
					"mission_steps": ["Identify the selector type used for an element with a [b]class[/b] named header."],
					"options": [
						{"text": "A. #header", "correct": false},
						{"text": "B. .header", "correct": true},
						{"text": "C. header", "correct": false},
						{"text": "D. @header", "correct": false},
					],
					"correct_output": ". selects classes!",
					"error_output": "Classes use the dot (.) selector.",
				},
				{
					"title": "ID Selector",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css",
					"code_lines": ["# How do you select an element with id='main'?"],
					"mission_steps": ["Identify the selector type used for an element with an [b]id[/b] named main."],
					"options": [
						{"text": "A. .main", "correct": false},
						{"text": "B. main", "correct": false},
						{"text": "C. #main", "correct": true},
						{"text": "D. *main", "correct": false},
					],
					"correct_output": "# selects IDs!",
					"error_output": "IDs use the hash (#) selector.",
				},
				{
					"title": "Padding vs Margin",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css",
					"code_lines": ["# Which property adds space INSIDE the element border?"],
					"mission_steps": ["Identify which property adds space [b]inside the element's border[/b]."],
					"options": [
						{"text": "A. margin", "correct": false},
						{"text": "B. padding", "correct": true},
						{"text": "C. border-spacing", "correct": false},
						{"text": "D. gap", "correct": false},
					],
					"correct_output": "Padding is inside the border!",
					"error_output": "Padding is space inside, margin is outside.",
				},
				{
					"title": "Color Values",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css",
					"code_lines": ["color: #ff0000;"],
					"mission_steps": ["Read the color value [b]#ff0000[/b] and identify its displayed color."],
					"options": [
						{"text": "A. Blue", "correct": false},
						{"text": "B. Green", "correct": false},
						{"text": "C. Red", "correct": true},
						{"text": "D. Yellow", "correct": false},
					],
					"correct_output": "#ff0000 is red!",
					"error_output": "#ff0000 = maximum red, no green, no blue.",
				},
				{
					"title": "Display Property",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css",
					"code_lines": ["# Which display value makes items sit side by side?"],
					"mission_steps": ["Identify the display value that places items [b]side by side[/b]."],
					"options": [
						{"text": "A. display: block", "correct": false},
						{"text": "B. display: none", "correct": false},
						{"text": "C. display: flex", "correct": true},
						{"text": "D. display: static", "correct": false},
					],
					"correct_output": "Flexbox arranges items in a row!",
					"error_output": "display: flex creates flexible layouts.",
				},
			]
		},
		# ── Student 4: TIMED — Flexbox ──
		{
			"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false,
			"questions": [
				{
					"title": "Justify Content",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css", "timed": true, "time_limit": 45,
					"code_lines": [".container {", "  display: flex;", "  justify-content: ___;", "}"],
					"mission_steps": ["Choose a value for [b]justify-content[/b] that centers items on the [b]main axis[/b]."],
					"options": [
						{"text": "A. flex-start", "correct": false},
						{"text": "B. space-between", "correct": false},
						{"text": "C. center", "correct": true},
						{"text": "D. flex-end", "correct": false},
					],
					"correct_output": "center aligns items to the middle!",
					"error_output": "justify-content: center centers horizontally.",
				},
				{
					"title": "Align Items",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css", "timed": true, "time_limit": 45,
					"code_lines": ["# align-items controls which axis in a row layout?"],
					"mission_steps": ["In a row layout, identify the axis controlled by [b]align-items[/b]."],
					"options": [
						{"text": "A. Horizontal (main axis)", "correct": false},
						{"text": "B. Vertical (cross axis)", "correct": true},
						{"text": "C. Z-axis (depth)", "correct": false},
						{"text": "D. It doesn't affect layout", "correct": false},
					],
					"correct_output": "align-items = cross axis!",
					"error_output": "align-items controls the cross axis.",
				},
				{
					"title": "Flex Direction",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css", "timed": true, "time_limit": 45,
					"code_lines": ["# Which value stacks flex items vertically?"],
					"mission_steps": ["Identify the flex-direction value that stacks items [b]vertically[/b]."],
					"options": [
						{"text": "A. flex-direction: row", "correct": false},
						{"text": "B. flex-direction: column", "correct": true},
						{"text": "C. flex-direction: wrap", "correct": false},
						{"text": "D. flex-direction: inline", "correct": false},
					],
					"correct_output": "column stacks vertically!",
					"error_output": "flex-direction: column stacks top to bottom.",
				},
				{
					"title": "Space Between",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css", "timed": true, "time_limit": 45,
					"code_lines": ["# justify-content: space-between does what?"],
					"mission_steps": ["Describe how [b]justify-content: space-between[/b] distributes items."],
					"options": [
						{"text": "A. Centers all items", "correct": false},
						{"text": "B. Puts equal space between items", "correct": true},
						{"text": "C. Removes all spacing", "correct": false},
						{"text": "D. Wraps items to next line", "correct": false},
					],
					"correct_output": "Items spread with equal gaps!",
					"error_output": "space-between distributes items evenly.",
				},
				{
					"title": "Flex Wrap",
					"type": "predict_output", "topic": "css",
					"file_name": "style.css", "timed": true, "time_limit": 45,
					"code_lines": ["# What property allows flex items to wrap to the next line?"],
					"mission_steps": ["Identify the property that lets flex items [b]wrap to another line[/b]."],
					"options": [
						{"text": "A. flex-wrap: wrap", "correct": true},
						{"text": "B. flex-flow: break", "correct": false},
						{"text": "C. overflow: wrap", "correct": false},
						{"text": "D. display: wrap", "correct": false},
					],
					"correct_output": "flex-wrap: wrap allows wrapping!",
					"error_output": "Use flex-wrap: wrap for multiline flex.",
				},
			]
		},
		# ── Student 5: MINI-BOSS — Debug responsive meta tag ──
		{
			"student_index": 4, "timed": false, "is_miniboss": true,
			"questions": [
				{
					"title": "Fix the Responsive Page",
					"id": "markup_miniboss_meta",
					"type": "free_type", "topic": "html",
					"file_name": "index.html",
					"code_lines": [
						"<!DOCTYPE html>",
						"<html>",
						"<head>",
						"  <title>My Site</title>",
						"  <!-- The page is not responsive on mobile! -->",
						"  <!-- Add the viewport meta tag below -->",
						"</head>",
						"<body>",
						"  <h1>Welcome</h1>",
						"</body>",
						"</html>",
					],
					"starter_code": "",
					"mission_steps": [
						"In [b]index.html[/b], make the page scale to the device width on mobile.",
						"Place the needed metadata inside the document's [b]<head>[/b].",
						"Include both the viewport width and an initial scale setting.",
					],
					"correct_answer": '<meta name="viewport" content="width=device-width, initial-scale=1.0">',
					"accept_patterns": ["meta", "viewport", "width=device-width"],
					"correct_output": "Page is now responsive!",
					"error_output": "Missing viewport meta tag.",
				},
			]
		},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR SYNTAX (Y1S2) — Python & Networking
# ═══════════════════════════════════════════════════════════════════════════════
static func _syntax_challenges() -> Array:
	return [
		{"student_index": 0, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Variable Assignment", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["x = 10", "print(x)"], "mission_steps": ["Trace the [b]variable assignment[/b] and identify the value displayed by print()."], "options": [{"text": "A. 10", "correct": true}, {"text": "B. x", "correct": false}, {"text": "C. Error", "correct": false}, {"text": "D. None", "correct": false}], "correct_output": "10", "error_output": "x holds the value 10."},
			{"title": "List Indexing", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["fruits = ['apple', 'banana', 'cherry']", "print(fruits[1])"], "mission_steps": ["Use Python's zero-based [b]list index[/b] to trace the value requested by [b][1][/b]."], "options": [{"text": "A. apple", "correct": false}, {"text": "B. banana", "correct": true}, {"text": "C. cherry", "correct": false}, {"text": "D. Error", "correct": false}], "correct_output": "banana", "error_output": "Lists are zero-indexed. Index 1 = banana."},
			{"title": "Dictionary Access", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["user = {'name': 'Alex', 'age': 20}", "print(user['name'])"], "mission_steps": ["Follow the dictionary lookup for the [b]name key[/b] and identify the value it returns."], "options": [{"text": "A. Alex", "correct": true}, {"text": "B. name", "correct": false}, {"text": "C. 20", "correct": false}, {"text": "D. Error", "correct": false}], "correct_output": "Alex", "error_output": "Dictionary keys access their values."},
			{"title": "String Concatenation", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["a = 'Hello'", "b = 'World'", "print(a + ' ' + b)"], "mission_steps": ["Trace how [b]string concatenation[/b] combines the two variables and the quoted separator."], "options": [{"text": "A. HelloWorld", "correct": false}, {"text": "B. Hello World", "correct": true}, {"text": "C. Error", "correct": false}, {"text": "D. Hello+World", "correct": false}], "correct_output": "Hello World", "error_output": "The + operator concatenates strings."},
			{"title": "Type Function", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["x = 3.14", "print(type(x))"], "mission_steps": ["Use [b]type(x)[/b] to identify the Python type of the assigned value."], "options": [{"text": "A. int", "correct": false}, {"text": "B. str", "correct": false}, {"text": "C. float", "correct": true}, {"text": "D. double", "correct": false}], "correct_output": "<class 'float'>", "error_output": "3.14 is a float."},
		]},
		{"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "For Loop Output", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["for i in range(3):", "    print(i)"], "mission_steps": ["Trace each loop iteration for [b]range(3)[/b] and record the value printed each time."], "options": [{"text": "A. 1 2 3", "correct": false}, {"text": "B. 0 1 2", "correct": true}, {"text": "C. 0 1 2 3", "correct": false}, {"text": "D. Error", "correct": false}], "correct_output": "0 1 2", "error_output": "range(3) produces 0, 1, 2."},
			{"title": "While Loop", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["x = 5", "while x > 3:", "    x -= 1", "print(x)"], "mission_steps": ["Trace the [b]while condition[/b] and decrement until the condition becomes false."], "options": [{"text": "A. 5", "correct": false}, {"text": "B. 4", "correct": false}, {"text": "C. 3", "correct": true}, {"text": "D. 0", "correct": false}], "correct_output": "3", "error_output": "Loop stops when x is no longer > 3."},
			{"title": "If/Elif Chain", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["grade = 85", "if grade >= 90:", "    print('A')", "elif grade >= 80:", "    print('B')", "else:", "    print('C')"], "mission_steps": ["Check the [b]if/elif conditions in order[/b] and determine which branch runs for this grade."], "options": [{"text": "A. A", "correct": false}, {"text": "B. B", "correct": true}, {"text": "C. C", "correct": false}, {"text": "D. Error", "correct": false}], "correct_output": "B", "error_output": "85 >= 80 is True, so B is printed."},
			{"title": "Boolean Logic", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["x = True", "y = False", "print(x and y)"], "mission_steps": ["Evaluate the [b]and expression[/b] using the two assigned Boolean values."], "options": [{"text": "A. True", "correct": false}, {"text": "B. False", "correct": true}, {"text": "C. None", "correct": false}, {"text": "D. Error", "correct": false}], "correct_output": "False", "error_output": "True AND False = False."},
			{"title": "List Length", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["items = [1, 2, 3, 4, 5]", "print(len(items))"], "mission_steps": ["Use [b]len(items)[/b] to count how many elements are in the list."], "options": [{"text": "A. 4", "correct": false}, {"text": "B. 5", "correct": true}, {"text": "C. 6", "correct": false}, {"text": "D. Error", "correct": false}], "correct_output": "5", "error_output": "len() counts elements."},
		]},
		{"student_index": 2, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Class Definition", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["# What keyword defines a class in Python?"], "mission_steps": ["Identify the Python [b]keyword that begins a class definition[/b]."], "options": [{"text": "A. def", "correct": false}, {"text": "B. class", "correct": true}, {"text": "C. struct", "correct": false}, {"text": "D. object", "correct": false}], "correct_output": "class defines a class!", "error_output": "Use the 'class' keyword."},
			{"title": "Init Method", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["# What is the constructor method called?"], "mission_steps": ["Identify the [b]initializer method[/b] Python calls when an instance is initialized."], "options": [{"text": "A. __init__", "correct": true}, {"text": "B. __new__", "correct": false}, {"text": "C. __start__", "correct": false}, {"text": "D. __create__", "correct": false}], "correct_output": "__init__ is the constructor!", "error_output": "__init__ initializes objects."},
			{"title": "Self Parameter", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["# What does 'self' refer to in a class method?"], "mission_steps": ["Identify what [b]self[/b] represents when a class method runs."], "options": [{"text": "A. The class itself", "correct": false}, {"text": "B. The current instance", "correct": true}, {"text": "C. The parent class", "correct": false}, {"text": "D. Nothing specific", "correct": false}], "correct_output": "self = current instance!", "error_output": "self refers to the object instance."},
			{"title": "Inheritance", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["class Dog(Animal):"], "mission_steps": ["Explain the [b]relationship between Dog and Animal[/b] shown in the class declaration."], "options": [{"text": "A. Dog contains Animal", "correct": false}, {"text": "B. Dog inherits from Animal", "correct": true}, {"text": "C. Dog creates Animal", "correct": false}, {"text": "D. Dog is equal to Animal", "correct": false}], "correct_output": "Dog inherits Animal!", "error_output": "Parentheses indicate inheritance."},
			{"title": "Object Creation", "type": "predict_output", "topic": "python", "file_name": "main.py", "code_lines": ["# How do you create an instance of class Car?"], "mission_steps": ["Identify how to create an [b]instance of the Car class[/b] in Python."], "options": [{"text": "A. Car.new()", "correct": false}, {"text": "B. new Car()", "correct": false}, {"text": "C. Car()", "correct": true}, {"text": "D. create Car", "correct": false}], "correct_output": "Call the class like a function!", "error_output": "In Python: my_car = Car()"},
		]},
		{"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "GET Request", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["# Which HTTP method retrieves data?"], "mission_steps": ["Identify the HTTP method used to [b]retrieve data[/b]."], "options": [{"text": "A. POST", "correct": false}, {"text": "B. GET", "correct": true}, {"text": "C. PUT", "correct": false}, {"text": "D. PATCH", "correct": false}], "correct_output": "GET retrieves data!", "error_output": "GET is for reading."},
			{"title": "POST Request", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["# Which HTTP method sends new data to the server?"], "mission_steps": ["Identify the HTTP method used to [b]send new data to the server[/b]."], "options": [{"text": "A. GET", "correct": false}, {"text": "B. DELETE", "correct": false}, {"text": "C. POST", "correct": true}, {"text": "D. HEAD", "correct": false}], "correct_output": "POST sends data!", "error_output": "POST creates new resources."},
			{"title": "Status 200", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["# What does status code 200 mean?"], "mission_steps": ["Interpret HTTP status code [b]200[/b]."], "options": [{"text": "A. Not Found", "correct": false}, {"text": "B. Server Error", "correct": false}, {"text": "C. OK / Success", "correct": true}, {"text": "D. Redirect", "correct": false}], "correct_output": "200 = OK!", "error_output": "200 means success."},
			{"title": "Status 500", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["# What does status code 500 mean?"], "mission_steps": ["Interpret HTTP status code [b]500[/b]."], "options": [{"text": "A. Client Error", "correct": false}, {"text": "B. Redirect", "correct": false}, {"text": "C. Not Found", "correct": false}, {"text": "D. Internal Server Error", "correct": true}], "correct_output": "500 = Server Error!", "error_output": "500 is a server-side error."},
			{"title": "DELETE Method", "type": "predict_output", "topic": "python", "file_name": "main.py", "timed": true, "time_limit": 45, "code_lines": ["# Which HTTP method removes a resource?"], "mission_steps": ["Identify the HTTP method used to [b]remove a resource[/b]."], "options": [{"text": "A. POST", "correct": false}, {"text": "B. PUT", "correct": false}, {"text": "C. GET", "correct": false}, {"text": "D. DELETE", "correct": true}], "correct_output": "DELETE removes resources!", "error_output": "DELETE is for removal."},
		]},
		{"student_index": 4, "timed": false, "is_miniboss": true, "questions": [
			{"title": "Fix the Constructor", "id": "syntax_miniboss_init", "type": "free_type", "topic": "python", "file_name": "student.py", "code_lines": ["class Student:", "    def __init__(self):", "        # This student has no name!", "        # Add: self.name = name", "        pass"], "starter_code": "", "mission_steps": ["This class needs a name parameter.", "Fix __init__ to accept 'name' and store it as self.name."], "correct_answer": "self.name = name", "accept_patterns": ["self.name", "= name"], "correct_output": "Student now has a name!", "error_output": "Add self.name = name inside __init__."},
		]},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR VIEW (Y2S1) — Django Setup & Routing
# ═══════════════════════════════════════════════════════════════════════════════
static func _view_challenges() -> Array:
	return [
		{"student_index": 0, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Virtual Environment", "type": "predict_output", "topic": "python", "file_name": "terminal", "code_lines": ["# What command creates a Python virtual environment?"], "mission_steps": ["Create the requested Python [b]virtual environment[/b] with the folder name [b]myenv[/b]."], "options": [{"text": "A. python -m venv myenv", "correct": true}, {"text": "B. pip install venv", "correct": false}, {"text": "C. django-admin venv", "correct": false}, {"text": "D. python create env", "correct": false}], "correct_output": "python -m venv!", "error_output": "Use python -m venv to create one."},
			{"title": "Install Django", "type": "predict_output", "topic": "python", "file_name": "terminal", "code_lines": ["# How do you install Django?"], "mission_steps": ["Install [b]Django[/b] in the active Python environment."], "options": [{"text": "A. npm install django", "correct": false}, {"text": "B. pip install django", "correct": true}, {"text": "C. apt-get django", "correct": false}, {"text": "D. python install django", "correct": false}], "correct_output": "pip install django!", "error_output": "pip is Python's package manager."},
			{"title": "Start Project", "type": "predict_output", "topic": "python", "file_name": "terminal", "code_lines": ["# Which command creates a new Django project?"], "mission_steps": ["Create a Django project named [b]mysite[/b]."], "options": [{"text": "A. django-admin startproject mysite", "correct": true}, {"text": "B. django create project", "correct": false}, {"text": "C. python new project", "correct": false}, {"text": "D. pip create mysite", "correct": false}], "correct_output": "django-admin startproject!", "error_output": "Use django-admin startproject."},
			{"title": "Start App", "type": "predict_output", "topic": "python", "file_name": "terminal", "code_lines": ["# How do you create a new app inside a Django project?"], "mission_steps": ["Create the [b]blog[/b] app from inside the Django project."], "options": [{"text": "A. django-admin startapp blog", "correct": false}, {"text": "B. python manage.py startapp blog", "correct": true}, {"text": "C. pip install blog", "correct": false}, {"text": "D. python create app blog", "correct": false}], "correct_output": "manage.py startapp!", "error_output": "Use manage.py startapp."},
			{"title": "Run Server", "type": "predict_output", "topic": "python", "file_name": "terminal", "code_lines": ["# Which command starts Django's development server?"], "mission_steps": ["Start the project's local [b]development server[/b]."], "options": [{"text": "A. python manage.py runserver", "correct": true}, {"text": "B. django run", "correct": false}, {"text": "C. npm start", "correct": false}, {"text": "D. python server.py", "correct": false}], "correct_output": "runserver starts the dev server!", "error_output": "Use manage.py runserver."},
		]},
		{"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "URL Mapping", "type": "predict_output", "topic": "python", "file_name": "urls.py", "timed": true, "time_limit": 45, "code_lines": ["# path('about/', views.___, name='about')"], "mission_steps": ["For the [b]about/[/b] route, identify the view function connected to the URL pattern."], "options": [{"text": "A. about_page", "correct": true}, {"text": "B. home_page", "correct": false}, {"text": "C. index", "correct": false}, {"text": "D. main", "correct": false}], "correct_output": "about_page matches /about/!", "error_output": "URL path names should match the view."},
			{"title": "View Return", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["def home(request):", "    return ___('home.html')"], "mission_steps": ["Identify the Django function used to [b]render an HTML template[/b] from a view."], "options": [{"text": "A. HttpResponse", "correct": false}, {"text": "B. render", "correct": true}, {"text": "C. redirect", "correct": false}, {"text": "D. template", "correct": false}], "correct_output": "render() renders templates!", "error_output": "render(request, template) is the standard."},
			{"title": "Include URLs", "type": "predict_output", "topic": "python", "file_name": "urls.py", "timed": true, "time_limit": 45, "code_lines": ["# How do you include an app's URLs in the project?"], "mission_steps": ["Identify how the project connects the [b]blog app URL patterns[/b] under their route prefix."], "options": [{"text": "A. path('blog/', include('blog.urls'))", "correct": true}, {"text": "B. path('blog/', blog.urls)", "correct": false}, {"text": "C. import blog.urls", "correct": false}, {"text": "D. url('blog/', blog)", "correct": false}], "correct_output": "include() connects app URLs!", "error_output": "Use include('app.urls')."},
			{"title": "Request Object", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["# Every Django view receives which parameter?"], "mission_steps": ["Identify the [b]first parameter[/b] Django passes to a view function."], "options": [{"text": "A. response", "correct": false}, {"text": "B. context", "correct": false}, {"text": "C. request", "correct": true}, {"text": "D. self", "correct": false}], "correct_output": "Views always get request!", "error_output": "The first parameter is always request."},
			{"title": "Template Folder", "type": "predict_output", "topic": "python", "file_name": "settings.py", "timed": true, "time_limit": 45, "code_lines": ["# Where does Django look for templates by default?"], "mission_steps": ["Identify the folder Django searches for [b]HTML templates[/b]."], "options": [{"text": "A. static/", "correct": false}, {"text": "B. templates/", "correct": true}, {"text": "C. views/", "correct": false}, {"text": "D. html/", "correct": false}], "correct_output": "templates/ folder!", "error_output": "Django looks in templates/ by default."},
		]},
		{"student_index": 2, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Template Variable", "type": "predict_output", "topic": "django", "file_name": "home.html", "code_lines": ["<h1>{{ title }}</h1>"], "mission_steps": ["Explain what the [b]template variable[/b] displays in the heading."], "options": [{"text": "A. Displays the variable 'title'", "correct": true}, {"text": "B. Creates a title tag", "correct": false}, {"text": "C. Runs Python code", "correct": false}, {"text": "D. Nothing", "correct": false}], "correct_output": "{{ }} outputs variables!", "error_output": "Double curly braces output template variables."},
			{"title": "Template Tag", "type": "predict_output", "topic": "django", "file_name": "base.html", "code_lines": ["{% block content %}{% endblock %}"], "mission_steps": ["Identify the purpose of the [b]block tag pair[/b] in a base template."], "options": [{"text": "A. Defines a replaceable section", "correct": true}, {"text": "B. Creates a div", "correct": false}, {"text": "C. Imports CSS", "correct": false}, {"text": "D. Loops over data", "correct": false}], "correct_output": "Blocks define overridable sections!", "error_output": "{% block %} creates template inheritance slots."},
			{"title": "For Loop in Template", "type": "predict_output", "topic": "django", "file_name": "list.html", "code_lines": ["{% for item in items %}", "  <li>{{ item }}</li>", "{% endfor %}"], "mission_steps": ["Trace what the [b]template loop[/b] renders for each item in the supplied collection."], "options": [{"text": "A. A list of items", "correct": true}, {"text": "B. A single item", "correct": false}, {"text": "C. An error", "correct": false}, {"text": "D. An empty page", "correct": false}], "correct_output": "It renders each item as a list!", "error_output": "{% for %} loops through template data."},
			{"title": "Extends Tag", "type": "predict_output", "topic": "django", "file_name": "child.html", "code_lines": ["{% extends 'base.html' %}"], "mission_steps": ["Identify how the child template relates to [b]base.html[/b]."], "options": [{"text": "A. Inherits from base.html", "correct": true}, {"text": "B. Imports base.html as CSS", "correct": false}, {"text": "C. Deletes base.html", "correct": false}, {"text": "D. Redirects to base.html", "correct": false}], "correct_output": "extends inherits the parent template!", "error_output": "{% extends %} enables template inheritance."},
			{"title": "If Tag", "type": "predict_output", "topic": "django", "file_name": "page.html", "code_lines": ["{% if user.is_authenticated %}", "  <p>Welcome!</p>", "{% endif %}"], "mission_steps": ["Determine when the content inside the [b]authentication condition[/b] appears."], "options": [{"text": "A. Always", "correct": false}, {"text": "B. Only if user is logged in", "correct": true}, {"text": "C. Never", "correct": false}, {"text": "D. Only on mobile", "correct": false}], "correct_output": "Shows only for logged-in users!", "error_output": "{% if %} checks conditions in templates."},
		]},
		{"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Load Static", "type": "predict_output", "topic": "django", "file_name": "base.html", "timed": true, "time_limit": 45, "code_lines": ["# What tag loads static files in Django templates?"], "mission_steps": ["Identify the template tag that enables [b]static-file references[/b]."], "options": [{"text": "A. {% load static %}", "correct": true}, {"text": "B. {% import static %}", "correct": false}, {"text": "C. {{ static }}", "correct": false}, {"text": "D. {% use static %}", "correct": false}], "correct_output": "{% load static %}!", "error_output": "Use {% load static %} at the top of templates."},
			{"title": "Static File Path", "type": "predict_output", "topic": "django", "file_name": "base.html", "timed": true, "time_limit": 45, "code_lines": ["<link rel='stylesheet' href=\"{% static '___.css' %}\">"], "mission_steps": ["Identify the project folder path used for a [b]CSS static file[/b]."], "options": [{"text": "A. templates/style", "correct": false}, {"text": "B. static/css/style", "correct": true}, {"text": "C. media/style", "correct": false}, {"text": "D. assets/style", "correct": false}], "correct_output": "CSS lives in static/css/!", "error_output": "Static files go in the static/ directory."},
			{"title": "STATICFILES_DIRS", "type": "predict_output", "topic": "python", "file_name": "settings.py", "timed": true, "time_limit": 45, "code_lines": ["# Where do you configure extra static file directories?"], "mission_steps": ["Identify the [b]settings option[/b] for additional static-file directories."], "options": [{"text": "A. STATICFILES_DIRS", "correct": true}, {"text": "B. STATIC_ROOT", "correct": false}, {"text": "C. MEDIA_URL", "correct": false}, {"text": "D. TEMPLATE_DIRS", "correct": false}], "correct_output": "STATICFILES_DIRS!", "error_output": "STATICFILES_DIRS lists additional static dirs."},
			{"title": "Static URL", "type": "predict_output", "topic": "python", "file_name": "settings.py", "timed": true, "time_limit": 45, "code_lines": ["STATIC_URL = '/static/'"], "mission_steps": ["Explain what [b]STATIC_URL[/b] defines for files in the browser."], "options": [{"text": "A. Where static files are stored on disk", "correct": false}, {"text": "B. The URL prefix for static files", "correct": true}, {"text": "C. The upload directory", "correct": false}, {"text": "D. The template directory", "correct": false}], "correct_output": "It's the URL prefix!", "error_output": "STATIC_URL is the web path prefix."},
			{"title": "Collectstatic", "type": "predict_output", "topic": "python", "file_name": "terminal", "timed": true, "time_limit": 45, "code_lines": ["# What command gathers static files for production?"], "mission_steps": ["Identify the management command that [b]collects static files for production[/b]."], "options": [{"text": "A. python manage.py collectstatic", "correct": true}, {"text": "B. python manage.py migrate", "correct": false}, {"text": "C. django collect", "correct": false}, {"text": "D. pip static", "correct": false}], "correct_output": "collectstatic gathers files!", "error_output": "Use collectstatic for production deployment."},
		]},
		{"student_index": 4, "timed": false, "is_miniboss": true, "questions": [
			{"title": "Fix the View Function", "id": "view_miniboss_request", "type": "free_type", "topic": "python", "file_name": "views.py", "code_lines": ["from django.shortcuts import render", "", "def my_view():", "    return render(request, 'home.html')"], "starter_code": "", "mission_steps": ["This view crashes because it's missing a parameter.", "Add the missing 'request' parameter to def my_view()."], "correct_answer": "def my_view(request):", "accept_patterns": ["def my_view(request)"], "correct_output": "View now accepts the request!", "error_output": "Views need the request parameter."},
		]},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR QUERY (Y2S2) — Databases & Models
# ═══════════════════════════════════════════════════════════════════════════════
static func _query_challenges() -> Array:
	return [
		{"student_index": 0, "timed": false, "is_miniboss": false, "questions": [
			{"title": "CharField", "type": "predict_output", "topic": "python", "file_name": "models.py", "code_lines": ["name = models.CharField(max_length=100)"], "mission_steps": ["Identify the kind of [b]text value[/b] stored by this model field."], "options": [{"text": "A. Numbers", "correct": false}, {"text": "B. Text strings", "correct": true}, {"text": "C. Files", "correct": false}, {"text": "D. Booleans", "correct": false}], "correct_output": "CharField stores text!", "error_output": "CharField is for short text."},
			{"title": "IntegerField", "type": "predict_output", "topic": "python", "file_name": "models.py", "code_lines": ["age = models.IntegerField()"], "mission_steps": ["Identify the kind of [b]number value[/b] stored by this model field."], "options": [{"text": "A. Decimal numbers", "correct": false}, {"text": "B. Text", "correct": false}, {"text": "C. Whole numbers", "correct": true}, {"text": "D. Dates", "correct": false}], "correct_output": "IntegerField stores whole numbers!", "error_output": "IntegerField = integers only."},
			{"title": "ForeignKey", "type": "predict_output", "topic": "python", "file_name": "models.py", "code_lines": ["author = models.ForeignKey(User, on_delete=models.CASCADE)"], "mission_steps": ["Determine the [b]relationship cardinality[/b] represented by this ForeignKey."], "options": [{"text": "A. Many-to-Many", "correct": false}, {"text": "B. One-to-One", "correct": false}, {"text": "C. Many-to-One", "correct": true}, {"text": "D. No relationship", "correct": false}], "correct_output": "ForeignKey = Many-to-One!", "error_output": "ForeignKey creates a many-to-one link."},
			{"title": "On Delete", "type": "predict_output", "topic": "python", "file_name": "models.py", "code_lines": ["# What does on_delete=models.CASCADE do?"], "mission_steps": ["Explain what [b]on_delete=models.CASCADE[/b] does to related records when the parent is deleted."], "options": [{"text": "A. Deletes the parent too", "correct": false}, {"text": "B. Deletes related objects when parent is deleted", "correct": true}, {"text": "C. Prevents deletion", "correct": false}, {"text": "D. Sets field to NULL", "correct": false}], "correct_output": "CASCADE deletes related objects!", "error_output": "CASCADE = delete children when parent goes."},
			{"title": "BooleanField", "type": "predict_output", "topic": "python", "file_name": "models.py", "code_lines": ["is_active = models.BooleanField(default=True)"], "mission_steps": ["Identify the [b]value types[/b] this model field can store."], "options": [{"text": "A. True or False", "correct": true}, {"text": "B. 0 to 100", "correct": false}, {"text": "C. Any text", "correct": false}, {"text": "D. Dates", "correct": false}], "correct_output": "BooleanField = True/False!", "error_output": "BooleanField stores True or False."},
		]},
		{"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Makemigrations", "type": "predict_output", "topic": "python", "file_name": "terminal", "timed": true, "time_limit": 45, "code_lines": ["# What does 'makemigrations' do?"], "mission_steps": ["Identify what [b]makemigrations[/b] creates from model changes."], "options": [{"text": "A. Applies changes to the database", "correct": false}, {"text": "B. Creates migration files from model changes", "correct": true}, {"text": "C. Deletes the database", "correct": false}, {"text": "D. Creates a new app", "correct": false}], "correct_output": "makemigrations creates migration files!", "error_output": "makemigrations detects model changes."},
			{"title": "Migrate", "type": "predict_output", "topic": "python", "file_name": "terminal", "timed": true, "time_limit": 45, "code_lines": ["# What does 'migrate' do?"], "mission_steps": ["Identify what [b]migrate[/b] applies to the database."], "options": [{"text": "A. Creates migration files", "correct": false}, {"text": "B. Applies migrations to the database", "correct": true}, {"text": "C. Starts the server", "correct": false}, {"text": "D. Installs Django", "correct": false}], "correct_output": "migrate applies changes!", "error_output": "migrate runs the SQL on the database."},
			{"title": "Migration Order", "type": "predict_output", "topic": "python", "file_name": "terminal", "timed": true, "time_limit": 45, "code_lines": ["# Which command runs FIRST?"], "mission_steps": ["Put the two migration actions in the correct [b]order[/b]: create migration files, then apply them."], "options": [{"text": "A. migrate then makemigrations", "correct": false}, {"text": "B. makemigrations then migrate", "correct": true}, {"text": "C. Only migrate is needed", "correct": false}, {"text": "D. Only makemigrations is needed", "correct": false}], "correct_output": "makemigrations THEN migrate!", "error_output": "Always makemigrations first."},
			{"title": "Show Migrations", "type": "predict_output", "topic": "python", "file_name": "terminal", "timed": true, "time_limit": 45, "code_lines": ["# How do you check which migrations have been applied?"], "mission_steps": ["Identify how to inspect which migrations are [b]applied or pending[/b]."], "options": [{"text": "A. python manage.py showmigrations", "correct": true}, {"text": "B. python manage.py checkmigrations", "correct": false}, {"text": "C. python manage.py migrate --list", "correct": false}, {"text": "D. django showmigrations", "correct": false}], "correct_output": "showmigrations lists them!", "error_output": "Use showmigrations to see status."},
			{"title": "Squash Migrations", "type": "predict_output", "topic": "python", "file_name": "terminal", "timed": true, "time_limit": 45, "code_lines": ["# What happens if you delete a migration file?"], "mission_steps": ["Assess the risk of deleting an existing [b]migration file[/b]."], "options": [{"text": "A. Nothing", "correct": false}, {"text": "B. Database resets", "correct": false}, {"text": "C. Future migrations may fail", "correct": true}, {"text": "D. Django auto-regenerates it", "correct": false}], "correct_output": "Migrations can break!", "error_output": "Deleting migrations can cause dependency errors."},
		]},
		{"student_index": 2, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Admin Registration", "type": "predict_output", "topic": "python", "file_name": "admin.py", "code_lines": ["# How do you register a model in the admin?"], "mission_steps": ["Identify the Django admin action that [b]registers a model[/b]."], "options": [{"text": "A. admin.site.register(Post)", "correct": true}, {"text": "B. admin.add(Post)", "correct": false}, {"text": "C. Post.register()", "correct": false}, {"text": "D. models.register(Post)", "correct": false}], "correct_output": "admin.site.register()!", "error_output": "Use admin.site.register(Model)."},
			{"title": "Superuser", "type": "predict_output", "topic": "python", "file_name": "terminal", "code_lines": ["# How do you create an admin superuser?"], "mission_steps": ["Identify the management action that creates an [b]admin superuser[/b]."], "options": [{"text": "A. python manage.py createsuperuser", "correct": true}, {"text": "B. django-admin createuser", "correct": false}, {"text": "C. python manage.py addadmin", "correct": false}, {"text": "D. pip install superuser", "correct": false}], "correct_output": "createsuperuser!", "error_output": "Use manage.py createsuperuser."},
			{"title": "Admin URL", "type": "predict_output", "topic": "python", "file_name": "urls.py", "code_lines": ["# What URL loads the Django admin panel?"], "mission_steps": ["Identify the default [b]URL path[/b] used to open Django admin."], "options": [{"text": "A. /admin/", "correct": true}, {"text": "B. /dashboard/", "correct": false}, {"text": "C. /panel/", "correct": false}, {"text": "D. /manage/", "correct": false}], "correct_output": "/admin/ is the default!", "error_output": "Django admin lives at /admin/."},
			{"title": "List Display", "type": "predict_output", "topic": "python", "file_name": "admin.py", "code_lines": ["class PostAdmin(admin.ModelAdmin):", "    list_display = ['title', 'author']"], "mission_steps": ["Explain what the [b]list_display setting[/b] controls in the admin interface."], "options": [{"text": "A. Shows these fields in the admin list view", "correct": true}, {"text": "B. Creates new fields", "correct": false}, {"text": "C. Deletes fields", "correct": false}, {"text": "D. Hides fields from forms", "correct": false}], "correct_output": "list_display customizes the list!", "error_output": "list_display controls which columns show."},
			{"title": "Admin Auto", "type": "predict_output", "topic": "python", "file_name": "admin.py", "code_lines": ["# Does Django admin give you CRUD operations automatically?"], "mission_steps": ["Determine which [b]admin operations[/b] become available after a model is registered."], "options": [{"text": "A. Yes, once the model is registered", "correct": true}, {"text": "B. No, you must write each view", "correct": false}, {"text": "C. Only Read operations", "correct": false}, {"text": "D. Only after running a command", "correct": false}], "correct_output": "Admin provides full CRUD!", "error_output": "Registration gives you Create, Read, Update, Delete."},
		]},
		{"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "All Objects", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["posts = Post.objects.all()"], "mission_steps": ["Explain what [b].all()[/b] returns for the Post model."], "options": [{"text": "A. The first post", "correct": false}, {"text": "B. All Post objects", "correct": true}, {"text": "C. A count", "correct": false}, {"text": "D. An error", "correct": false}], "correct_output": ".all() returns everything!", "error_output": ".all() returns a QuerySet of all objects."},
			{"title": "Filter Objects", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["posts = Post.objects.filter(author='admin')"], "mission_steps": ["Explain how [b].filter()[/b] uses the supplied condition."], "options": [{"text": "A. Returns posts matching the condition", "correct": true}, {"text": "B. Deletes matching posts", "correct": false}, {"text": "C. Returns one post", "correct": false}, {"text": "D. Creates a new post", "correct": false}], "correct_output": ".filter() returns matching objects!", "error_output": ".filter() returns a filtered QuerySet."},
			{"title": "Get Object", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["post = Post.objects.get(id=1)"], "mission_steps": ["Explain what [b].get()[/b] returns and what happens if the match is not unique."], "options": [{"text": "A. A QuerySet", "correct": false}, {"text": "B. Exactly one object", "correct": true}, {"text": "C. A list", "correct": false}, {"text": "D. None", "correct": false}], "correct_output": ".get() returns exactly one!", "error_output": ".get() returns a single object or raises an error."},
			{"title": "Create Object", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["Post.objects.create(title='New', author=user)"], "mission_steps": ["Identify what [b].create()[/b] does with a new model instance."], "options": [{"text": "A. Makes and saves a new object", "correct": true}, {"text": "B. Just makes it in memory", "correct": false}, {"text": "C. Updates an existing object", "correct": false}, {"text": "D. Deletes an object", "correct": false}], "correct_output": ".create() makes AND saves!", "error_output": ".create() instantiates and saves in one step."},
			{"title": "Delete Object", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["post.delete()"], "mission_steps": ["Identify the effect of calling [b].delete()[/b] on this model instance."], "options": [{"text": "A. Removes from database", "correct": true}, {"text": "B. Hides it temporarily", "correct": false}, {"text": "C. Archives it", "correct": false}, {"text": "D. Sets it to None", "correct": false}], "correct_output": ".delete() removes from DB!", "error_output": ".delete() permanently removes the object."},
		]},
		{"student_index": 4, "timed": false, "is_miniboss": true, "questions": [
			{"title": "Write the QuerySet", "id": "query_miniboss_filter", "type": "free_type", "topic": "python", "file_name": "views.py", "code_lines": ["from django.contrib.auth.models import User", "", "# The intern needs to find the user named 'admin'", "# Write the QuerySet to get that user:"], "starter_code": "", "mission_steps": ["In [b]views.py[/b], use the imported [b]User model[/b] to retrieve the account with the requested username using a single-object lookup."], "correct_answer": "User.objects.get(username='admin')", "accept_patterns": ["User.objects.get", "username", "admin"], "correct_output": "User found!", "error_output": "Use User.objects.get(username='admin')."},
		]},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR TOKEN (Y3S1) — Forms & CSRF
# ═══════════════════════════════════════════════════════════════════════════════
static func _token_challenges() -> Array:
	return [
		{"student_index": 0, "timed": false, "is_miniboss": false, "questions": [
			{"title": "CSRF Token", "type": "predict_output", "topic": "django", "file_name": "form.html", "code_lines": ["<form method='POST'>", "  {% csrf_token %}", "  <input name='data'>", "</form>"], "mission_steps": ["Identify which web attack the [b]CSRF token[/b] in this POST form helps prevent."], "options": [{"text": "A. SQL Injection", "correct": false}, {"text": "B. Cross-Site Request Forgery", "correct": true}, {"text": "C. XSS", "correct": false}, {"text": "D. Brute Force", "correct": false}], "correct_output": "CSRF protection!", "error_output": "csrf_token prevents cross-site request forgery."},
			{"title": "Form Method", "type": "predict_output", "topic": "django", "file_name": "form.html", "code_lines": ["# Why use method='POST' for forms that change data?"], "mission_steps": ["Explain why this data-changing form uses [b]POST[/b]."], "options": [{"text": "A. POST is faster", "correct": false}, {"text": "B. POST sends data in the body, not URL", "correct": true}, {"text": "C. GET doesn't work with forms", "correct": false}, {"text": "D. POST caches better", "correct": false}], "correct_output": "POST hides data from the URL!", "error_output": "POST puts data in the request body."},
			{"title": "ModelForm", "type": "predict_output", "topic": "python", "file_name": "forms.py", "code_lines": ["class PostForm(forms.ModelForm):", "    class Meta:", "        model = Post", "        fields = ['title', 'body']"], "mission_steps": ["Identify how a [b]ModelForm[/b] relates a form to a Django model."], "options": [{"text": "A. Auto-generates a form from a model", "correct": true}, {"text": "B. Creates a new model", "correct": false}, {"text": "C. Deletes form data", "correct": false}, {"text": "D. Validates URLs", "correct": false}], "correct_output": "ModelForm auto-generates from the model!", "error_output": "ModelForm creates forms from models."},
			{"title": "is_valid()", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["if form.is_valid():", "    form.save()"], "mission_steps": ["Determine what [b]form.is_valid()[/b] checks before the form is saved."], "options": [{"text": "A. If user is logged in", "correct": false}, {"text": "B. If all form fields pass validation", "correct": true}, {"text": "C. If the database is connected", "correct": false}, {"text": "D. If the template exists", "correct": false}], "correct_output": "is_valid() validates form data!", "error_output": "is_valid() checks all field constraints."},
			{"title": "POST Data", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["# How do you access submitted form data in a view?"], "mission_steps": ["Identify where a view reads [b]submitted form data[/b] from a POST request."], "options": [{"text": "A. request.POST['field']", "correct": true}, {"text": "B. request.GET['field']", "correct": false}, {"text": "C. request.data['field']", "correct": false}, {"text": "D. form.data['field']", "correct": false}], "correct_output": "request.POST accesses form data!", "error_output": "POST data is in request.POST."},
		]},
		{"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Form Action", "type": "predict_output", "topic": "django", "file_name": "form.html", "timed": true, "time_limit": 45, "code_lines": ["<form action='{% url \"submit\" %}' method='POST'>"], "mission_steps": ["Explain how the form [b]action[/b] chooses where submitted data is sent."], "options": [{"text": "A. Links to a named URL", "correct": true}, {"text": "B. Creates a new URL", "correct": false}, {"text": "C. Deletes the form", "correct": false}, {"text": "D. Refreshes the page", "correct": false}], "correct_output": "{% url %} resolves named URLs!", "error_output": "action points the form to a named route."},
			{"title": "Input Types", "type": "predict_output", "topic": "django", "file_name": "form.html", "timed": true, "time_limit": 45, "code_lines": ["<input type='email' name='user_email'>"], "mission_steps": ["Identify the browser-side format check added by the [b]email input type[/b]."], "options": [{"text": "A. Checks for @ symbol", "correct": true}, {"text": "B. No validation", "correct": false}, {"text": "C. Password masking", "correct": false}, {"text": "D. File upload", "correct": false}], "correct_output": "type=email validates format!", "error_output": "email input checks for valid email format."},
			{"title": "Required Attr", "type": "predict_output", "topic": "django", "file_name": "form.html", "timed": true, "time_limit": 45, "code_lines": ["<input type='text' name='name' required>"], "mission_steps": ["Explain what the [b]required attribute[/b] does when a field is empty."], "options": [{"text": "A. Makes the field optional", "correct": false}, {"text": "B. Prevents submission if empty", "correct": true}, {"text": "C. Hides the field", "correct": false}, {"text": "D. Auto-fills the field", "correct": false}], "correct_output": "required blocks empty submissions!", "error_output": "required prevents empty form submissions."},
			{"title": "Textarea", "type": "predict_output", "topic": "django", "file_name": "form.html", "timed": true, "time_limit": 45, "code_lines": ["# Which HTML element creates a multi-line text input?"], "mission_steps": ["Identify the HTML element intended for [b]multi-line text input[/b]."], "options": [{"text": "A. <input type='text'>", "correct": false}, {"text": "B. <textarea>", "correct": true}, {"text": "C. <p>", "correct": false}, {"text": "D. <div contenteditable>", "correct": false}], "correct_output": "<textarea> for multi-line!", "error_output": "Use <textarea> for multi-line input."},
			{"title": "Form Errors", "type": "predict_output", "topic": "django", "file_name": "form.html", "timed": true, "time_limit": 45, "code_lines": ["{{ form.errors }}"], "mission_steps": ["Determine what [b]form.errors[/b] displays after validation fails."], "options": [{"text": "A. Validation error messages", "correct": true}, {"text": "B. Server logs", "correct": false}, {"text": "C. Nothing", "correct": false}, {"text": "D. The form HTML", "correct": false}], "correct_output": "form.errors shows validation messages!", "error_output": "form.errors contains field validation errors."},
		]},
		{"student_index": 2, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Secret Key", "type": "predict_output", "topic": "python", "file_name": "settings.py", "code_lines": ["SECRET_KEY = 'django-insecure-...'"], "mission_steps": ["Assess whether the project [b]SECRET_KEY[/b] can be shared publicly."], "options": [{"text": "A. Yes, it's just a name", "correct": false}, {"text": "B. No, it must stay secret", "correct": true}, {"text": "C. It doesn't matter", "correct": false}, {"text": "D. Only share with teammates", "correct": false}], "correct_output": "SECRET_KEY must stay private!", "error_output": "Never commit SECRET_KEY to public repos."},
			{"title": "DEBUG Mode", "type": "predict_output", "topic": "python", "file_name": "settings.py", "code_lines": ["DEBUG = True"], "mission_steps": ["Assess the security risk of [b]DEBUG = True[/b] in production."], "options": [{"text": "A. Yes, for better logs", "correct": false}, {"text": "B. It doesn't matter", "correct": false}, {"text": "C. No, it exposes sensitive info", "correct": true}, {"text": "D. Always True", "correct": false}], "correct_output": "DEBUG = False in production!", "error_output": "DEBUG True exposes stack traces to attackers."},
			{"title": "Allowed Hosts", "type": "predict_output", "topic": "python", "file_name": "settings.py", "code_lines": ["ALLOWED_HOSTS = []"], "mission_steps": ["Identify what production [b]ALLOWED_HOSTS[/b] should contain."], "options": [{"text": "A. Your domain name", "correct": true}, {"text": "B. Nothing", "correct": false}, {"text": "C. 'localhost' only", "correct": false}, {"text": "D. '*' is safest", "correct": false}], "correct_output": "Add your domain to ALLOWED_HOSTS!", "error_output": "Specify your actual domain for security."},
			{"title": "HTTPS", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# Why is HTTPS important?"], "mission_steps": ["Identify what [b]HTTPS[/b] protects while data travels between browser and server."], "options": [{"text": "A. It encrypts data in transit", "correct": true}, {"text": "B. It makes the site faster", "correct": false}, {"text": "C. It improves CSS rendering", "correct": false}, {"text": "D. It's only needed for APIs", "correct": false}], "correct_output": "HTTPS encrypts communication!", "error_output": "HTTPS prevents eavesdropping on data."},
			{"title": "SQL Injection", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# How does Django ORM prevent SQL injection?"], "mission_steps": ["Explain how Django ORM queries reduce [b]SQL injection[/b] risk."], "options": [{"text": "A. By parameterizing queries automatically", "correct": true}, {"text": "B. By blocking all SQL", "correct": false}, {"text": "C. By encrypting queries", "correct": false}, {"text": "D. It doesn't prevent it", "correct": false}], "correct_output": "ORM parameterizes queries!", "error_output": "Django ORM uses parameterized queries."},
		]},
		{"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Redirect", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["from django.shortcuts import redirect", "return redirect('home')"], "mission_steps": ["Identify where [b]redirect()[/b] sends the browser after a view response."], "options": [{"text": "A. Sends user to another URL", "correct": true}, {"text": "B. Renders a template", "correct": false}, {"text": "C. Deletes the session", "correct": false}, {"text": "D. Returns JSON", "correct": false}], "correct_output": "redirect() sends to another URL!", "error_output": "redirect() issues an HTTP redirect."},
			{"title": "Messages", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["from django.contrib import messages", "messages.success(request, 'Saved!')"], "mission_steps": ["Identify what the [b]messages framework[/b] shows to a user after an action."], "options": [{"text": "A. Shows flash messages to the user", "correct": true}, {"text": "B. Sends emails", "correct": false}, {"text": "C. Logs to a file", "correct": false}, {"text": "D. Creates database records", "correct": false}], "correct_output": "Messages shows flash notifications!", "error_output": "Messages framework displays one-time alerts."},
			{"title": "GET vs POST", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["if request.method == 'POST':"], "mission_steps": ["Explain why a view checks [b]request.method[/b] when handling a form."], "options": [{"text": "A. To handle form submissions vs page loads", "correct": true}, {"text": "B. To check if user is admin", "correct": false}, {"text": "C. To validate CSRF", "correct": false}, {"text": "D. To check the browser", "correct": false}], "correct_output": "Separate GET (show) from POST (submit)!", "error_output": "GET renders, POST processes."},
			{"title": "Sanitization", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["# Why sanitize user input?"], "mission_steps": ["Identify the security goal of [b]sanitizing user input[/b]."], "options": [{"text": "A. To prevent malicious code injection", "correct": true}, {"text": "B. To speed up the database", "correct": false}, {"text": "C. To reduce file size", "correct": false}, {"text": "D. It's not important", "correct": false}], "correct_output": "Sanitization prevents attacks!", "error_output": "Always sanitize to prevent XSS and injection."},
			{"title": "CSRF Exempt", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["@csrf_exempt", "def api_view(request):"], "mission_steps": ["Review the security trade-off of applying [b]csrf_exempt[/b] to a view."], "options": [{"text": "A. Disables CSRF checks for this view", "correct": true}, {"text": "B. Adds extra CSRF protection", "correct": false}, {"text": "C. Creates a new token", "correct": false}, {"text": "D. Blocks all POST requests", "correct": false}], "correct_output": "csrf_exempt skips CSRF check!", "error_output": "Use carefully — only for API endpoints."},
		]},
		{"student_index": 4, "timed": false, "is_miniboss": true, "questions": [
			{"title": "Add CSRF to the Form", "id": "token_miniboss_csrf", "type": "free_type", "topic": "django", "file_name": "form.html", "code_lines": ["<form method='POST'>", "  <!-- This form is missing CSRF protection! -->", "  <input type='text' name='title'>", "  <button type='submit'>Save</button>", "</form>"], "starter_code": "", "mission_steps": ["Keep the existing input and Save button.", "Add Django's CSRF protection inside the [b]POST form[/b] before its [b]title input[/b]."], "correct_answer": "{% csrf_token %}", "accept_patterns": ["csrf_token"], "correct_output": "Form is now protected!", "error_output": "form.html: Add the CSRF tag inside the complete POST form, before the text input."},
		]},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR AUTH (Y3S2) — Authentication & CRUD
# ═══════════════════════════════════════════════════════════════════════════════
static func _auth_challenges() -> Array:
	return [
		{"student_index": 0, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Login View", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["from django.contrib.auth import authenticate, login"], "mission_steps": ["Explain the role of [b]authenticate()[/b] in a login flow."], "options": [{"text": "A. Checks username and password", "correct": true}, {"text": "B. Creates a new user", "correct": false}, {"text": "C. Logs the user out", "correct": false}, {"text": "D. Resets the password", "correct": false}], "correct_output": "authenticate() verifies credentials!", "error_output": "authenticate() checks username/password."},
			{"title": "Login Required", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["@login_required", "def dashboard(request):"], "mission_steps": ["Determine what access restriction [b]login_required[/b] applies to this view."], "options": [{"text": "A. Redirects to login if not authenticated", "correct": true}, {"text": "B. Creates a user account", "correct": false}, {"text": "C. Logs the user out", "correct": false}, {"text": "D. Shows an error page", "correct": false}], "correct_output": "login_required blocks anonymous users!", "error_output": "It redirects unauthenticated users to login."},
			{"title": "User Model", "type": "predict_output", "topic": "python", "file_name": "models.py", "code_lines": ["from django.contrib.auth.models import User"], "mission_steps": ["Identify which account information Django's [b]built-in User model[/b] already provides."], "options": [{"text": "A. Username, password, email built-in", "correct": true}, {"text": "B. Only username", "correct": false}, {"text": "C. Nothing, you build from scratch", "correct": false}, {"text": "D. Only email", "correct": false}], "correct_output": "User has username, password, email!", "error_output": "Django's User model is feature-complete."},
			{"title": "Logout", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["from django.contrib.auth import logout", "logout(request)"], "mission_steps": ["Explain what [b]logout()[/b] changes about the current user session."], "options": [{"text": "A. Clears the session and logs user out", "correct": true}, {"text": "B. Deletes the user account", "correct": false}, {"text": "C. Redirects to homepage", "correct": false}, {"text": "D. Nothing", "correct": false}], "correct_output": "logout() ends the session!", "error_output": "logout() clears the user's session."},
			{"title": "Session Auth", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# How does Django track logged-in users?"], "mission_steps": ["Identify how Django [b]tracks a logged-in user[/b] across requests."], "options": [{"text": "A. Session cookies", "correct": true}, {"text": "B. URL parameters", "correct": false}, {"text": "C. HTTP headers only", "correct": false}, {"text": "D. Local storage", "correct": false}], "correct_output": "Sessions use cookies!", "error_output": "Django uses session cookies for auth."},
		]},
		{"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Create View", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["# In CRUD, what does Create do?"], "mission_steps": ["Identify the [b]Create[/b] operation in CRUD and the kind of data change it makes."], "options": [{"text": "A. Adds a new record", "correct": true}, {"text": "B. Reads a record", "correct": false}, {"text": "C. Removes a record", "correct": false}, {"text": "D. Modifies a record", "correct": false}], "correct_output": "Create = new record!", "error_output": "C in CRUD = Create."},
			{"title": "Read View", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["# In CRUD, what does Read do?"], "mission_steps": ["Identify the [b]Read[/b] operation in CRUD and what it does with existing data."], "options": [{"text": "A. Adds data", "correct": false}, {"text": "B. Retrieves and displays data", "correct": true}, {"text": "C. Deletes data", "correct": false}, {"text": "D. Updates data", "correct": false}], "correct_output": "Read = retrieve data!", "error_output": "R in CRUD = Read."},
			{"title": "Update View", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["# In CRUD, what does Update do?"], "mission_steps": ["Identify the [b]Update[/b] operation in CRUD and what it changes."], "options": [{"text": "A. Creates new data", "correct": false}, {"text": "B. Deletes data", "correct": false}, {"text": "C. Modifies existing data", "correct": true}, {"text": "D. Reads data", "correct": false}], "correct_output": "Update = modify existing!", "error_output": "U in CRUD = Update."},
			{"title": "Delete Confirm", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["# Why show a confirmation page before DELETE?"], "mission_steps": ["Explain why a user should confirm a [b]destructive delete action[/b]."], "options": [{"text": "A. To prevent accidental deletion", "correct": true}, {"text": "B. It's required by Django", "correct": false}, {"text": "C. To log the action", "correct": false}, {"text": "D. It's just a convention", "correct": false}], "correct_output": "Confirmation prevents accidents!", "error_output": "Always confirm destructive actions."},
			{"title": "pk Parameter", "type": "predict_output", "topic": "python", "file_name": "urls.py", "timed": true, "time_limit": 45, "code_lines": ["path('post/<int:pk>/', views.post_detail)"], "mission_steps": ["Interpret the [b]<int:pk>[/b] URL converter and the value it captures."], "options": [{"text": "A. The post's primary key as an integer", "correct": true}, {"text": "B. A string URL slug", "correct": false}, {"text": "C. The page number", "correct": false}, {"text": "D. The user ID", "correct": false}], "correct_output": "pk = primary key!", "error_output": "<int:pk> captures the object's ID."},
		]},
		{"student_index": 2, "timed": false, "is_miniboss": false, "questions": [
			{"title": "Permission Denied", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["# What status code is 'Forbidden'?"], "mission_steps": ["Identify the HTTP status code associated with [b]Forbidden[/b]."], "options": [{"text": "A. 401", "correct": false}, {"text": "B. 403", "correct": true}, {"text": "C. 404", "correct": false}, {"text": "D. 500", "correct": false}], "correct_output": "403 = Forbidden!", "error_output": "403 means the server understood but refuses."},
			{"title": "Object Ownership", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["if post.author != request.user:", "    return HttpResponseForbidden()"], "mission_steps": ["Explain what the [b]owner comparison[/b] checks before allowing an edit."], "options": [{"text": "A. That only the author can edit", "correct": true}, {"text": "B. That the post exists", "correct": false}, {"text": "C. That the user is admin", "correct": false}, {"text": "D. That the user is logged in", "correct": false}], "correct_output": "Only the author can modify!", "error_output": "This enforces object-level ownership."},
			{"title": "get_object_or_404", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["post = get_object_or_404(Post, pk=pk)"], "mission_steps": ["Determine what happens when [b]get_object_or_404()[/b] cannot find a matching object."], "options": [{"text": "A. Returns None", "correct": false}, {"text": "B. Raises a 404 error", "correct": true}, {"text": "C. Creates a new post", "correct": false}, {"text": "D. Redirects to home", "correct": false}], "correct_output": "404 if not found!", "error_output": "get_object_or_404 raises Http404 if missing."},
			{"title": "UserCreationForm", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["from django.contrib.auth.forms import UserCreationForm"], "mission_steps": ["Identify what account-creation task [b]UserCreationForm[/b] supports."], "options": [{"text": "A. A registration form with password validation", "correct": true}, {"text": "B. A login form", "correct": false}, {"text": "C. A password reset form", "correct": false}, {"text": "D. An admin form", "correct": false}], "correct_output": "Built-in registration form!", "error_output": "UserCreationForm handles signup with validation."},
			{"title": "Password Hashing", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# Does Django store passwords as plain text?"], "mission_steps": ["Assess whether Django stores a user's [b]password[/b] as readable plain text."], "options": [{"text": "A. Yes", "correct": false}, {"text": "B. No, it hashes them", "correct": true}, {"text": "C. It encrypts them", "correct": false}, {"text": "D. It stores them in cookies", "correct": false}], "correct_output": "Django hashes passwords!", "error_output": "Passwords are hashed, never stored as plain text."},
		]},
		{"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Class-Based Views", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["class PostListView(ListView):", "    model = Post"], "mission_steps": ["Identify what a [b]ListView[/b] displays from its model."], "options": [{"text": "A. Displays a list of objects", "correct": true}, {"text": "B. Creates objects", "correct": false}, {"text": "C. Deletes objects", "correct": false}, {"text": "D. Updates objects", "correct": false}], "correct_output": "ListView lists objects!", "error_output": "ListView renders a queryset as a template."},
			{"title": "DetailView", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["class PostDetailView(DetailView):", "    model = Post"], "mission_steps": ["Identify how many model objects a [b]DetailView[/b] is intended to display."], "options": [{"text": "A. Shows a single object", "correct": true}, {"text": "B. Lists all objects", "correct": false}, {"text": "C. Edits an object", "correct": false}, {"text": "D. Deletes an object", "correct": false}], "correct_output": "DetailView shows one object!", "error_output": "DetailView renders a single object detail page."},
			{"title": "CreateView", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["class PostCreateView(CreateView):", "    model = Post", "    fields = ['title', 'body']"], "mission_steps": ["Identify what [b]CreateView[/b] helps a user do with a model."], "options": [{"text": "A. Provides a form to create objects", "correct": true}, {"text": "B. Lists objects", "correct": false}, {"text": "C. Deletes objects", "correct": false}, {"text": "D. Updates objects", "correct": false}], "correct_output": "CreateView provides a creation form!", "error_output": "CreateView handles object creation."},
			{"title": "DeleteView", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["class PostDeleteView(DeleteView):", "    model = Post", "    success_url = '/'"], "mission_steps": ["Explain when [b]success_url[/b] is used after a DeleteView action."], "options": [{"text": "A. Where to go after successful deletion", "correct": true}, {"text": "B. The URL of the delete form", "correct": false}, {"text": "C. The URL to cancel", "correct": false}, {"text": "D. The API endpoint", "correct": false}], "correct_output": "success_url redirects after delete!", "error_output": "success_url is the post-action redirect."},
			{"title": "Mixin", "type": "predict_output", "topic": "python", "file_name": "views.py", "timed": true, "time_limit": 45, "code_lines": ["class PostCreateView(LoginRequiredMixin, CreateView):"], "mission_steps": ["Identify the access requirement added by [b]LoginRequiredMixin[/b] to a class-based view."], "options": [{"text": "A. Requires login for CBVs", "correct": true}, {"text": "B. Creates a login form", "correct": false}, {"text": "C. Logs the user out", "correct": false}, {"text": "D. Adds admin permissions", "correct": false}], "correct_output": "LoginRequiredMixin guards class-based views!", "error_output": "It's the CBV equivalent of @login_required."},
		]},
		{"student_index": 4, "timed": false, "is_miniboss": true, "questions": [
			{"title": "Fix the Login Check", "id": "auth_miniboss_login", "type": "free_type", "topic": "python", "file_name": "views.py", "code_lines": ["from django.contrib.auth import authenticate, login", "", "def login_view(request):", "    if request.method == 'POST':", "        username = request.POST['username']", "        password = request.POST['password']", "        # Authenticate the user below:"], "starter_code": "", "mission_steps": ["This login view doesn't authenticate anyone.", "In [b]views.py[/b], call Django's credential checker with the submitted [b]username[/b] and [b]password[/b], then store its result."], "correct_answer": "user = authenticate(request, username=username, password=password)", "accept_patterns": ["authenticate", "username=username", "password=password"], "correct_output": "Authentication works!", "error_output": "Use authenticate(request, username=..., password=...)."},
		]},
	]

# ═══════════════════════════════════════════════════════════════════════════════
# PROFESSOR REST (Y3MID) — REST APIs
# ═══════════════════════════════════════════════════════════════════════════════
static func _rest_challenges() -> Array:
	return [
		{"student_index": 0, "timed": false, "is_miniboss": false, "questions": [
			{"title": "REST Meaning", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# What does REST stand for?"], "mission_steps": ["Identify what the acronym [b]REST[/b] expands to."], "options": [{"text": "A. Representational State Transfer", "correct": true}, {"text": "B. Remote Server Technology", "correct": false}, {"text": "C. Request-Send-Transfer", "correct": false}, {"text": "D. Resource State Tracking", "correct": false}], "correct_output": "Representational State Transfer!", "error_output": "REST = Representational State Transfer."},
			{"title": "JSON Format", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# What data format do REST APIs typically use?"], "mission_steps": ["Identify the [b]data format[/b] commonly used in REST API responses."], "options": [{"text": "A. XML", "correct": false}, {"text": "B. HTML", "correct": false}, {"text": "C. JSON", "correct": true}, {"text": "D. CSV", "correct": false}], "correct_output": "JSON is standard for APIs!", "error_output": "REST APIs typically use JSON."},
			{"title": "Serializer", "type": "predict_output", "topic": "python", "file_name": "serializers.py", "code_lines": ["class PostSerializer(serializers.ModelSerializer):", "    class Meta:", "        model = Post", "        fields = '__all__'"], "mission_steps": ["Explain how a [b]serializer[/b] connects model data with API data."], "options": [{"text": "A. Converts model data to JSON", "correct": true}, {"text": "B. Validates passwords", "correct": false}, {"text": "C. Creates database tables", "correct": false}, {"text": "D. Renders HTML templates", "correct": false}], "correct_output": "Serializers convert to JSON!", "error_output": "Serializers transform models to/from JSON."},
			{"title": "API Endpoint", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# What is an API endpoint?"], "mission_steps": ["Identify what an API [b]endpoint[/b] represents in a request."], "options": [{"text": "A. A URL that returns data", "correct": true}, {"text": "B. A database table", "correct": false}, {"text": "C. A frontend component", "correct": false}, {"text": "D. A CSS class", "correct": false}], "correct_output": "Endpoints are data URLs!", "error_output": "API endpoints are URLs that serve data."},
			{"title": "Status 201", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# What does HTTP status 201 mean?"], "mission_steps": ["Interpret HTTP status code [b]201[/b] after a request."], "options": [{"text": "A. OK", "correct": false}, {"text": "B. Created", "correct": true}, {"text": "C. Not Found", "correct": false}, {"text": "D. Unauthorized", "correct": false}], "correct_output": "201 = Created!", "error_output": "201 means a new resource was created."},
		]},
		{"student_index": 1, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "GET /api/posts/", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["GET /api/posts/"], "mission_steps": ["Interpret what [b]GET /api/posts/[/b] asks the collection endpoint to return."], "options": [{"text": "A. All posts as JSON", "correct": true}, {"text": "B. A single post", "correct": false}, {"text": "C. Creates a post", "correct": false}, {"text": "D. Deletes all posts", "correct": false}], "correct_output": "GET /api/posts/ = list all!", "error_output": "GET on a collection returns all items."},
			{"title": "POST /api/posts/", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["POST /api/posts/"], "mission_steps": ["Interpret the purpose of [b]POST /api/posts/[/b] for the collection endpoint."], "options": [{"text": "A. Lists posts", "correct": false}, {"text": "B. Creates a new post", "correct": true}, {"text": "C. Deletes a post", "correct": false}, {"text": "D. Updates a post", "correct": false}], "correct_output": "POST = create new!", "error_output": "POST on a collection creates a new item."},
			{"title": "PUT /api/posts/1/", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["PUT /api/posts/1/"], "mission_steps": ["Determine what [b]PUT /api/posts/1/[/b] does to the specified resource."], "options": [{"text": "A. Replaces post 1 entirely", "correct": true}, {"text": "B. Gets post 1", "correct": false}, {"text": "C. Deletes post 1", "correct": false}, {"text": "D. Creates post 1", "correct": false}], "correct_output": "PUT = full replacement!", "error_output": "PUT replaces the entire resource."},
			{"title": "DELETE /api/posts/1/", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["DELETE /api/posts/1/"], "mission_steps": ["Determine the effect of [b]DELETE /api/posts/1/[/b] on the specified resource."], "options": [{"text": "A. Gets post 1", "correct": false}, {"text": "B. Updates post 1", "correct": false}, {"text": "C. Creates post 1", "correct": false}, {"text": "D. Removes post 1", "correct": true}], "correct_output": "DELETE = remove!", "error_output": "DELETE removes the specified resource."},
			{"title": "PATCH vs PUT", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["# What is the difference between PUT and PATCH?"], "mission_steps": ["Compare how [b]PUT[/b] and [b]PATCH[/b] change an existing resource."], "options": [{"text": "A. PUT replaces all, PATCH updates part", "correct": true}, {"text": "B. They are the same", "correct": false}, {"text": "C. PATCH replaces all, PUT updates part", "correct": false}, {"text": "D. Neither modifies data", "correct": false}], "correct_output": "PUT = full, PATCH = partial!", "error_output": "PUT is full replacement, PATCH is partial update."},
		]},
		{"student_index": 2, "timed": false, "is_miniboss": false, "questions": [
			{"title": "ViewSet", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["class PostViewSet(viewsets.ModelViewSet):", "    queryset = Post.objects.all()", "    serializer_class = PostSerializer"], "mission_steps": ["Identify the set of API operations provided by a [b]ModelViewSet[/b]."], "options": [{"text": "A. Full CRUD API automatically", "correct": true}, {"text": "B. Only list view", "correct": false}, {"text": "C. Only create view", "correct": false}, {"text": "D. A login form", "correct": false}], "correct_output": "ModelViewSet = full CRUD API!", "error_output": "ModelViewSet provides list, create, update, delete."},
			{"title": "Router", "type": "predict_output", "topic": "python", "file_name": "urls.py", "code_lines": ["router = DefaultRouter()", "router.register('posts', PostViewSet)"], "mission_steps": ["Explain what a DRF [b]router[/b] creates from a registered ViewSet."], "options": [{"text": "A. Auto-generates API URLs", "correct": true}, {"text": "B. Creates database tables", "correct": false}, {"text": "C. Validates data", "correct": false}, {"text": "D. Authenticates users", "correct": false}], "correct_output": "Router auto-generates URLs!", "error_output": "Routers map ViewSets to URL patterns."},
			{"title": "Authentication", "type": "predict_output", "topic": "python", "file_name": "settings.py", "code_lines": ["REST_FRAMEWORK = {", "    'DEFAULT_AUTHENTICATION_CLASSES': [", "        'rest_framework.authentication.TokenAuthentication',", "    ]", "}"], "mission_steps": ["Identify how [b]TokenAuthentication[/b] identifies the caller of an API request."], "options": [{"text": "A. Uses API tokens to identify users", "correct": true}, {"text": "B. Uses cookies", "correct": false}, {"text": "C. Uses CSRF tokens", "correct": false}, {"text": "D. Uses passwords directly", "correct": false}], "correct_output": "API tokens authenticate requests!", "error_output": "TokenAuthentication uses bearer tokens."},
			{"title": "Permissions", "type": "predict_output", "topic": "python", "file_name": "views.py", "code_lines": ["permission_classes = [IsAuthenticated]"], "mission_steps": ["Determine which callers [b]IsAuthenticated[/b] allows to access this view."], "options": [{"text": "A. Blocks anonymous API access", "correct": true}, {"text": "B. Allows anyone", "correct": false}, {"text": "C. Requires admin", "correct": false}, {"text": "D. Checks CORS", "correct": false}], "correct_output": "IsAuthenticated blocks anonymous!", "error_output": "Only authenticated users can access."},
			{"title": "CORS", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "code_lines": ["# What is CORS?"], "mission_steps": ["Expand [b]CORS[/b] and identify the web boundary it addresses."], "options": [{"text": "A. Cross-Origin Resource Sharing", "correct": true}, {"text": "B. Client-Origin Request System", "correct": false}, {"text": "C. A Python library", "correct": false}, {"text": "D. A database feature", "correct": false}], "correct_output": "Cross-Origin Resource Sharing!", "error_output": "CORS controls cross-domain access."},
		]},
		{"student_index": 3, "timed": true, "time_limit": 45, "is_miniboss": false, "questions": [
			{"title": "Pagination", "type": "predict_output", "topic": "python", "file_name": "settings.py", "timed": true, "time_limit": 45, "code_lines": ["'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination'"], "mission_steps": ["Explain how [b]pagination[/b] changes the size of each API response."], "options": [{"text": "A. Limits results per page", "correct": true}, {"text": "B. Sorts results", "correct": false}, {"text": "C. Filters results", "correct": false}, {"text": "D. Caches results", "correct": false}], "correct_output": "Pagination limits per page!", "error_output": "Pagination splits large result sets."},
			{"title": "Throttling", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["# What is API throttling?"], "mission_steps": ["Identify what request behavior [b]API throttling[/b] limits."], "options": [{"text": "A. Limiting request rate per user", "correct": true}, {"text": "B. Speeding up responses", "correct": false}, {"text": "C. Compressing data", "correct": false}, {"text": "D. Encrypting requests", "correct": false}], "correct_output": "Throttling limits request rate!", "error_output": "Throttling prevents API abuse."},
			{"title": "Content Type", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["# What Content-Type header is used for JSON?"], "mission_steps": ["Identify the [b]Content-Type header[/b] used to label a JSON response."], "options": [{"text": "A. text/html", "correct": false}, {"text": "B. application/json", "correct": true}, {"text": "C. text/json", "correct": false}, {"text": "D. application/xml", "correct": false}], "correct_output": "application/json!", "error_output": "JSON uses application/json Content-Type."},
			{"title": "Browsable API", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["# What is DRF's browsable API?"], "mission_steps": ["Identify how DRF's [b]Browsable API[/b] helps a developer inspect an endpoint."], "options": [{"text": "A. A web interface to test your API", "correct": true}, {"text": "B. A mobile app", "correct": false}, {"text": "C. A command-line tool", "correct": false}, {"text": "D. A database viewer", "correct": false}], "correct_output": "A web UI for testing APIs!", "error_output": "The browsable API lets you test endpoints in a browser."},
			{"title": "Versioning", "type": "predict_output", "topic": "python", "file_name": "concepts.txt", "timed": true, "time_limit": 45, "code_lines": ["# Why version your API (e.g., /api/v1/posts/)?"], "mission_steps": ["Explain why [b]API versioning[/b] matters for existing clients."], "options": [{"text": "A. To maintain backward compatibility", "correct": true}, {"text": "B. To make URLs shorter", "correct": false}, {"text": "C. For SEO", "correct": false}, {"text": "D. It's not important", "correct": false}], "correct_output": "Versioning maintains compatibility!", "error_output": "API versioning prevents breaking old clients."},
		]},
		{"student_index": 4, "timed": false, "is_miniboss": true, "questions": [
			{"title": "Write the Serializer", "id": "rest_miniboss_serializer", "type": "free_type", "topic": "python", "file_name": "serializers.py", "code_lines": ["from rest_framework import serializers", "from .models import Post", "", "# Write a serializer for the Post model", "# It should include all fields"], "starter_code": "", "mission_steps": ["In [b]serializers.py[/b], define [b]PostSerializer[/b] as a model-backed serializer.", "Use a nested [b]Meta[/b] class to connect [b]Post[/b] and expose [b]all model fields[/b]."], "correct_answer": "class PostSerializer(serializers.ModelSerializer):\n    class Meta:\n        model = Post\n        fields = '__all__'", "accept_patterns": ["PostSerializer", "ModelSerializer", "model = Post", "fields"], "correct_output": "Serializer is ready!", "error_output": "Use ModelSerializer with Meta class."},
		]},
	]
