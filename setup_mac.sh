#!/bin/bash
# Setup script for ATS Resume Tailor

echo "🚀 Setting up ATS-Beating Resume Tailor..."

# Create project directory
mkdir -p resume-tailor-app
cd resume-tailor-app

# Install required packages
echo "📦 Installing Python packages..."
pip3 install flask google-generativeai python-docx PyPDF2 --quiet

# Create app.py
echo "📝 Creating app.py..."
cat > app.py << 'APPEOF'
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
APPEOF

# Create templates directory
mkdir -p templates

# Create index.html
echo "🎨 Creating index.html..."
cat > templates/index.html << 'HTMLEOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ATS-Beating Resume Tailor</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            padding: 40px 20px;
        }
        .container { max-width: 1200px; margin: 0 auto; }
        h1 {
            text-align: center;
            color: white;
            font-size: 2.5rem;
            margin-bottom: 10px;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.2);
        }
        .subtitle {
            text-align: center;
            color: rgba(255,255,255,0.9);
            font-size: 1.1rem;
            margin-bottom: 40px;
        }
        .input-section {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 20px;
            margin-bottom: 30px;
        }
        @media (max-width: 768px) {
            .input-section { grid-template-columns: 1fr; }
        }
        .input-box {
            background: white;
            border-radius: 12px;
            padding: 20px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.2);
        }
        .input-box label {
            display: block;
            font-weight: 600;
            color: #333;
            margin-bottom: 10px;
            font-size: 1.1rem;
        }
        .file-upload-container {
            margin-bottom: 15px;
            padding: 15px;
            background: #f8f9fa;
            border-radius: 8px;
            border: 2px dashed #ddd;
            text-align: center;
        }
        .file-upload-container:hover { border-color: #667eea; }
        .file-upload-container input[type="file"] { display: none; }
        .file-upload-label {
            display: inline-block;
            padding: 10px 20px;
            background: #667eea;
            color: white;
            border-radius: 6px;
            cursor: pointer;
            font-size: 0.9rem;
        }
        .file-upload-label:hover { background: #5a6fd6; }
        .file-name {
            margin-top: 10px;
            font-size: 0.85rem;
            color: #666;
        }
        .or-divider {
            text-align: center;
            color: #999;
            margin: 10px 0;
            font-size: 0.9rem;
        }
        .input-box textarea {
            width: 100%;
            height: 250px;
            border: 2px solid #e0e0e0;
            border-radius: 8px;
            padding: 15px;
            font-size: 14px;
            line-height: 1.6;
            resize: vertical;
        }
        .input-box textarea:focus { outline: none; border-color: #667eea; }
        .tailor-btn {
            display: block;
            width: 100%;
            max-width: 300px;
            margin: 0 auto 30px;
            padding: 18px 40px;
            background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
            color: white;
            border: none;
            border-radius: 50px;
            font-size: 1.2rem;
            font-weight: 600;
            cursor: pointer;
            box-shadow: 0 5px 20px rgba(245, 87, 108, 0.4);
        }
        .tailor-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(245, 87, 108, 0.5);
        }
        .tailor-btn:disabled {
            background: #ccc;
            cursor: not-allowed;
        }
        .result-section {
            background: white;
            border-radius: 12px;
            padding: 30px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.2);
            display: none;
        }
        .result-section.visible { display: block; }
        .result-header {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 20px;
            flex-wrap: wrap;
            gap: 10px;
        }
        .result-header h2 { color: #333; font-size: 1.5rem; }
        .action-buttons { display: flex; gap: 10px; flex-wrap: wrap; }
        .copy-btn {
            padding: 10px 20px;
            background: #667eea;
            color: white;
            border: none;
            border-radius: 8px;
            cursor: pointer;
            font-weight: 500;
        }
        .copy-btn:hover { background: #5a6fd6; }
        .copy-btn.download { background: #28a745; }
        .copy-btn.download:hover { background: #218838; }
        .result-text {
            background: #f8f9fa;
            border-radius: 8px;
            padding: 20px;
            font-size: 14px;
            line-height: 1.8;
            white-space: pre-wrap;
            max-height: 500px;
            overflow-y: auto;
            border: 1px solid #e0e0e0;
        }
        .loading { display: none; text-align: center; padding: 40px; }
        .loading.visible { display: block; }
        .spinner {
            border: 4px solid #f3f3f3;
            border-top: 4px solid #667eea;
            border-radius: 50%;
            width: 50px;
            height: 50px;
            animation: spin 1s linear infinite;
            margin: 0 auto 20px;
        }
        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }
        .error-message {
            background: #fee;
            color: #c00;
            padding: 15px;
            border-radius: 8px;
            margin-bottom: 20px;
            display: none;
        }
        .error-message.visible { display: block; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🎯 ATS-Beating Resume Tailor</h1>
        <p class="subtitle">Upload your resume, paste the job description, get an optimized resume.</p>

        <div class="input-section">
            <div class="input-box">
                <label for="resume">📄 Your Current Resume</label>
                
                <div class="file-upload-container">
                    <input type="file" id="resumeFile" accept=".txt,.pdf,.docx" onchange="handleFileUpload()">
                    <label for="resumeFile" class="file-upload-label">
                        📁 Upload Resume File
                    </label>
                    <div class="file-name" id="resumeFileName">Supports: PDF, DOCX, TXT</div>
                </div>
                
                <div class="or-divider">— OR —</div>
                
                <textarea 
                    id="resume" 
                    placeholder="Or paste your resume here..."
                ></textarea>
            </div>
            <div class="input-box">
                <label for="jobDescription">💼 Target Job Description</label>
                <textarea 
                    id="jobDescription" 
                    placeholder="Paste the job description here..."
                ></textarea>
            </div>
        </div>

        <button class="tailor-btn" onclick="tailorResume()">✨ Tailor My Resume</button>

        <div class="loading" id="loading">
            <div class="spinner"></div>
            <p style="color: #666; font-size: 1.1rem;">Analyzing job description and optimizing your resume...</p>
        </div>

        <div class="error-message" id="errorMessage"></div>

        <div class="result-section" id="resultSection">
            <div class="result-header">
                <h2>✅ Your Tailored Resume</h2>
                <div class="action-buttons">
                    <button class="copy-btn" onclick="copyResult()">📋 Copy</button>
                    <button class="copy-btn download" onclick="downloadResume()">⬇️ Download .DOCX</button>
                </div>
            </div>
            <div class="result-text" id="resultText"></div>
        </div>
    </div>

    <script>
        let tailoredContent = '';

        async function handleFileUpload() {
            const fileInput = document.getElementById('resumeFile');
            const fileNameDisplay = document.getElementById('resumeFileName');
            const resumeTextarea = document.getElementById('resume');
            
            if (!fileInput.files || !fileInput.files[0]) return;
            
            const file = fileInput.files[0];
            fileNameDisplay.textContent = `Selected: ${file.name}`;
            fileNameDisplay.textContent = `Extracting from ${file.name}...`;
            
            const formData = new FormData();
            formData.append('file', file);
            
            try {
                const response = await fetch('/extract-text', {
                    method: 'POST',
                    body: formData
                });
                
                const data = await response.json();
                
                if (response.ok && data.success) {
                    resumeTextarea.value = data.text;
                    fileNameDisplay.textContent = `✓ Loaded: ${file.name}`;
                    fileNameDisplay.style.color = '#28a745';
                } else {
                    showError(data.error || 'Failed to extract text from file');
                    fileNameDisplay.textContent = 'Supports: PDF, DOCX, TXT';
                    fileNameDisplay.style.color = '#666';
                    fileInput.value = '';
                }
            } catch (error) {
                showError('Network error while processing file.');
                console.error('Error:', error);
                fileNameDisplay.textContent = 'Supports: PDF, DOCX, TXT';
                fileNameDisplay.style.color = '#666';
                fileInput.value = '';
            }
        }

        async function tailorResume() {
            const resume = document.getElementById('resume').value.trim();
            const jobDescription = document.getElementById('jobDescription').value.trim();
            const loading = document.getElementById('loading');
            const resultSection = document.getElementById('resultSection');
            const errorMessage = document.getElementById('errorMessage');
            const resultText = document.getElementById('resultText');
            const btn = document.querySelector('.tailor-btn');

            errorMessage.classList.remove('visible');
            resultSection.classList.remove('visible');
            
            if (!resume) {
                showError('Please upload or paste your resume in the first box.');
                return;
            }
            if (!jobDescription) {
                showError('Please paste the job description in the second box.');
                return;
            }

            loading.classList.add('visible');
            btn.disabled = true;

            try {
                const response = await fetch('/tailor', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        resume: resume,
                        job_description: jobDescription
                    })
                });

                const data = await response.json();

                if (response.ok && data.success) {
                    tailoredContent = data.tailored_resume;
                    resultText.textContent = tailoredContent;
                    resultSection.classList.add('visible');
                    resultSection.scrollIntoView({ behavior: 'smooth', block: 'start' });
                } else {
                    showError(data.error || 'An error occurred. Please try again.');
                }
            } catch (error) {
                showError('Network error. Please check your connection.');
                console.error('Error:', error);
            } finally {
                loading.classList.remove('visible');
                btn.disabled = false;
            }
        }

        function showError(message) {
            const errorMessage = document.getElementById('errorMessage');
            errorMessage.textContent = message;
            errorMessage.classList.add('visible');
        }

        function copyResult() {
            if (!tailoredContent) return;

            navigator.clipboard.writeText(tailoredContent).then(() => {
                const copyBtn = event.target;
                const originalText = copyBtn.textContent;
                copyBtn.textContent = '✓ Copied!';
                setTimeout(() => {
                    copyBtn.textContent = originalText;
                }, 2000);
            }).catch(err => {
                console.error('Failed to copy:', err);
                alert('Failed to copy. Please select and copy manually.');
            });
        }

        async function downloadResume() {
            if (!tailoredContent) {
                alert('No resume content to download. Please tailor your resume first.');
                return;
            }

            try {
                const response = await fetch('/download', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ resume: tailoredContent })
                });

                if (response.ok) {
                    const blob = await response.blob();
                    const url = window.URL.createObjectURL(blob);
                    const a = document.createElement('a');
                    a.href = url;
                    a.download = 'tailored_resume.docx';
                    document.body.appendChild(a);
                    a.click();
                    window.URL.revokeObjectURL(url);
                    document.body.removeChild(a);
                    
                    const downloadBtn = event.target;
                    const originalText = downloadBtn.textContent;
                    downloadBtn.textContent = '✓ Downloaded!';
                    setTimeout(() => {
                        downloadBtn.textContent = originalText;
                    }, 2000);
                } else {
                    alert('Failed to generate document. Please try again.');
                }
            } catch (error) {
                console.error('Download error:', error);
                alert('Download failed. Please try again.');
            }
        }
    </script>
</body>
</html>
HTMLEOF

echo ""
echo "✅ Setup complete!"
echo ""
echo "📍 Project created in: $(pwd)"
echo ""
echo "🔑 NEXT STEPS:"
echo "1. Get your FREE API key: https://aistudio.google.com/app/apikey"
echo "2. Set the API key:"
echo "   export GEMINI_API_KEY=your-api-key-here"
echo "3. Run the app:"
echo "   cd $(pwd)"
echo "   python3 app.py"
echo "4. Open browser: http://localhost:5000"
echo ""
echo "🎉 You'll see the upload button and download feature!"
