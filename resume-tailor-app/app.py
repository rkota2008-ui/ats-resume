from flask import Flask, render_template, request, jsonify, send_file
import google.generativeai as genai
import os
import io
from werkzeug.utils import secure_filename

app = Flask(__name__)

# Initialize Google Gemini client
gemini_model = None
if os.environ.get("GEMINI_API_KEY"):
    genai.configure(api_key=os.environ["GEMINI_API_KEY"])
    gemini_model = genai.GenerativeModel('gemini-1.5-flash')


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/tailor", methods=["POST"])
def tailor_resume():
    data = request.get_json()
    
    if not data:
        return jsonify({"error": "No data provided"}), 400
    
    resume = data.get("resume", "")
    job_description = data.get("job_description", "")
    
    if not resume or not job_description:
        return jsonify({"error": "Both resume and job description are required"}), 400
    
    if not gemini_model:
        return jsonify({
            "error": "Gemini API key not configured. Get your free key at https://aistudio.google.com/app/apikey",
            "tailored_resume": None
        }), 503
    
    try:
        prompt = f"""You are an expert resume writer specializing in ATS optimization.

Rewrite the following resume to naturally incorporate keywords from the job description.

GUIDELINES:
1. Preserve original experience - do not fabricate
2. Weave in relevant keywords naturally
3. Use similar phrasing as the job posting
4. Maintain professional tone
5. Keep basic structure (summary, experience, education, skills)

JOB DESCRIPTION:
{job_description}

ORIGINAL RESUME:
{resume}

Provide only the tailored resume content:"""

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
            return jsonify({"error": "Unsupported file format. Upload .txt, .pdf, or .docx"}), 400
        
        if not text_content.strip():
            return jsonify({"error": "Could not extract text. File might be empty or image-based."}), 400
        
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
    data = request.get_json()
    
    if not data:
        return jsonify({"error": "No data provided"}), 400
    
    resume_text = data.get("resume", "")
    
    if not resume_text:
        return jsonify({"error": "No resume content provided"}), 400
    
    try:
        from docx import Document
        
        doc = Document()
        doc.add_heading('Tailored Resume', 0)
        
        paragraphs = resume_text.split('\n')
        for paragraph in paragraphs:
            if paragraph.strip():
                doc.add_paragraph(paragraph.strip())
        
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
        return jsonify({"error": "DOCX creation requires python-docx"}), 503
    except Exception as e:
        return jsonify({"error": f"Error creating document: {str(e)}"}), 500


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)
