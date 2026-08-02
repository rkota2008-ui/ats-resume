# ATS-Beating Resume Tailor

A dead-simple web app that optimizes your resume for Applicant Tracking Systems (ATS).

## How It Works

1. Paste your current resume in Box A
2. Paste the target job description in Box B
3. Click "Tailor"
4. The AI rewrites your resume to naturally weave in keywords and phrasing from the job description

## Setup

### Prerequisites
- Python 3.8+
- A **FREE** Google Gemini API key (get yours at https://aistudio.google.com/app/apikey)

### Installation

1. Install dependencies:
```bash
pip install flask google-generativeai
```

2. Set your Gemini API key as an environment variable:
```bash
export GEMINI_API_KEY=your-api-key-here
```

3. Run the application:
```bash
python app.py
```

4. Open your browser and navigate to `http://localhost:5000`

## Usage

- **Resume Box**: Paste your current resume (plain text format works best)
- **Job Description Box**: Paste the full job posting/description
- **Tailor Button**: Click to generate your optimized resume
- **Copy Button**: Copy the tailored resume to your clipboard

## Features

- ✅ ATS keyword optimization
- ✅ Natural language integration (no keyword stuffing)
- ✅ Preserves your actual experience
- ✅ Professional formatting
- ✅ Clean, modern UI
- ✅ Responsive design (works on mobile)
- ✅ One-click copy to clipboard
- ✅ **FREE API** - No credit card required for Google Gemini

## Notes

- The AI will NOT fabricate new experiences - it only reframes your existing experience using the job's language
- Results are optimized for both ATS scanners and human readers
- Requires an active internet connection (calls Google Gemini API)
- Uses the `gemini-1.5-flash` model for fast, high-quality results
- Get your free API key at: https://aistudio.google.com/app/apikey