import fitz  # PyMuPDF
import re
import openpyxl
from openpyxl import Workbook

def extract_printed_page_number(page):
    blocks = page.get_text("blocks")
    page_height = page.rect.height
    page_width = page.rect.width

    candidates = []

    for block in blocks:
        x0, y0, x1, y1, text, *_ = block

        # Restrict to header/footer regions
        in_header = y1 < page_height * 0.1
        in_footer = y0 > page_height * 0.9

        if in_header or in_footer:
            cleaned = text.strip()
            # Match common printed page formats: "Page 3", "3", "- 3 -"
            match = re.search(r'\b(?:Page\s*)?(\d{1,4})\b', cleaned, re.IGNORECASE)
            if match:
                candidates.append(int(match.group(1)))

    # Return the most likely number (usually there's only one)
    return candidates[0] if candidates else None

def extract_from_pdf(pdf_path):
    doc = fitz.open(pdf_path)
    uppercase_words = {}
    italic_phrases = {}

    for i, page in enumerate(doc):
        printed_page = extract_printed_page_number(page)
        printed_page_str = str(printed_page) if printed_page else f"Internal {i+1}"

        blocks = page.get_text("dict")["blocks"]
        for block in blocks:
            if "lines" not in block:
                continue
            for line in block["lines"]:
                for span in line["spans"]:
                    text = span["text"]

                    # Uppercase words
                    matches = re.findall(r'\b[A-Z]{2,}\b', text)
                    for word in matches:
                        if word not in uppercase_words:
                            uppercase_words[word] = printed_page_str

                    # Italic phrases
                    if span.get("flags", 0) & 2:
                        phrase = text.strip()
                        if phrase and phrase not in italic_phrases:
                            italic_phrases[phrase] = printed_page_str

    return uppercase_words, italic_phrases

def save_to_excel(uppercase_words, italic_phrases, output_path):
    wb = Workbook()

    # Uppercase sheet
    ws1 = wb.active
    ws1.title = "Uppercase Words"
    ws1.append(["Text", "Page"])
    for word in sorted(uppercase_words):
        ws1.append([word, uppercase_words[word]])

    # Italic sheet
    ws2 = wb.create_sheet(title="Italic Phrases")
    ws2.append(["Text", "Page"])
    for phrase in sorted(italic_phrases):
        ws2.append([phrase, italic_phrases[phrase]])

    wb.save(output_path)

# Example usage
pdf_path = "/home/raihanfs/shared-files/314_Laporan Seminar 3.pdf"
output_excel = "pdf_extraction_results.xlsx"

uppercase_words, italic_phrases = extract_from_pdf(pdf_path)
save_to_excel(uppercase_words, italic_phrases, output_excel)

print(f"✅ Results saved to {output_excel}")
