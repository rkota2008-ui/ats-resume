from flask import Flask, render_template, request, jsonify, send_file
import google.generativeai as genai
import os
import io
from werkzeug.utils import secure_filename

app = Flask(__name__)

# Initialize Google Gemini client (requires GEMINI_API_KEY environment variable)
# Get your free API key at: https://aistudio.google.com/app/apikey
gemini_model = None
if os.environ.get("GEMINI_API_KEY"):
    genai.configure(api_key=os.environ["GEMINI_API_KEY"])
    gemini_model = genai.GenerativeModel('gemini-1.5-flash')


@app.route("/")
def index():
    """Render the main page with two text boxes and a Tailor button."""
    return render_template("index.html")


@app.route("/tailor", methods=["POST"])
def tailor_resume():
    """Receive resume and job description, return tailored resume."""
    data = request.get_json()
    
    if not data:
        return jsonify({"error": "No data provided"}), 400
    
    resume = data.get("resume", "")
    job_description = data.get("job_description", "")
    
    if not resume or not job_description:
        return jsonify({"error": "Both resume and job description are required"}), 400
    
    if not gemini_model:
        return jsonify({
            "error": "Gemini API key not configured. Please set the GEMINI_API_KEY environment variable. Get your free key at https://aistudio.google.com/app/apikey",
            "tailored_resume": None
        }), 503
    
    try:
        # Create a prompt that instructs the AI to tailor the resume
        prompt = f"""You are an expert resume writer specializing in ATS (Applicant Tracking System) optimization.

Your task is to rewrite the following resume to naturally incorporate keywords, skills, and phrasing from the job description below. 

IMPORTANT GUIDELINES:
1. Preserve the original experience and accomplishments - do not fabricate new experiences
2. Naturally weave in relevant keywords from the job description
3. Use similar phrasing and terminology as the job posting
4. Maintain a professional tone
5. Keep the same basic structure (summary, experience, education, skills)
6. Only emphasize relevant experiences that match the job requirements
7. Do not lie or exaggerate - just reframe existing experience using the job's language

JOB DESCRIPTION:
{job_description}

ORIGINAL RESUME:
{resume}

Please provide only the tailored resume content, no additional commentary:"""

        response = gemini_model.generate_content(prompt)
        
        tailored_resume = response.text.strip()
        
        return jsonify({
            "success": True,
            "tailored_resume": tailored_resume
        })
        
    except Exception as e:
        return jsonify({
            "error": f"An error occurred: {str(e)}",
            "tailored_resume": None
        }), 500


@app.route("/extract-text", methods=["POST"])
def extract_text():
    """Extract text from uploaded resume file (PDF, DOCX, TXT)."""
    if 'file' not in request.files:
        return jsonify({"error": "No file uploaded"}), 400
    
    file = request.files['file']
    
    if file.filename == '':
        return jsonify({"error": "No file selected"}), 400
    
    try:
        filename = file.filename.lower()
        text_content = ""
        
        if filename.endswith('.txt'):
            text_content = file.read().decode('utf-8')
        elif filename.endswith('.pdf'):
            # Try to use PyPDF2 if available, otherwise fall back to simple extraction
            try:
                import PyPDF2
                from io import BytesIO
                pdf_reader = PyPDF2.PdfReader(BytesIO(file.read()))
                for page in pdf_reader.pages:
                    text_content += page.extract_text() + "\n"
            except ImportError:
                return jsonify({
                    "error": "PDF support requires PyPDF2. Install with: pip install PyPDF2",
                    "text": ""
                }), 503
        elif filename.endswith('.docx'):
            # Try to use python-docx if available
            try:
                from docx import Document
                from io import BytesIO
                doc = Document(BytesIO(file.read()))
                text_content = "\n".join([paragraph.text for paragraph in doc.paragraphs])
            except ImportError:
                return jsonify({
                    "error": "DOCX support requires python-docx. Install with: pip install python-docx",
                    "text": ""
                }), 503
        else:
            return jsonify({"error": "Unsupported file format. Please upload .txt, .pdf, or .docx files"}), 400
        
        if not text_content.strip():
            return jsonify({"error": "Could not extract text from file. The file might be empty or image-based."}), 400
        
        return jsonify({
            "success": True,
            "text": text_content
        })
        
    except Exception as e:
        return jsonify({
            "error": f"Error processing file: {str(e)}"
        }), 500


@app.route("/download", methods=["POST"])
def download_resume():
    """Download tailored resume as a .docx file."""
    data = request.get_json()
    
    if not data:
        return jsonify({"error": "No data provided"}), 400
    
    resume_text = data.get("resume", "")
    
    if not resume_text:
        return jsonify({"error": "No resume content provided"}), 400
    
    try:
        from docx import Document
        
        # Create a Word document
        doc = Document()
        doc.add_heading('Tailored Resume', 0)
        
        # Split text into paragraphs and add to document
        paragraphs = resume_text.split('\n')
        for paragraph in paragraphs:
            if paragraph.strip():
                doc.add_paragraph(paragraph.strip())
        
        # Save to bytes buffer
        buffer = io.BytesIO()
        doc.save(buffer)
        buffer.seek(0)
        
        return send_file(
            buffer,
            mimetype='application/vnd.openxmlformats-officedocument.wordprocessingml.document',
            as_attachment=True,
            download_name='tailored_resume.docx'
        )
        
    except ImportError:
        return jsonify({"error": "DOCX creation requires python-docx. Install with: pip install python-docx"}), 503
    except Exception as e:
        return jsonify({"error": f"Error creating document: {str(e)}"}), 500


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)
