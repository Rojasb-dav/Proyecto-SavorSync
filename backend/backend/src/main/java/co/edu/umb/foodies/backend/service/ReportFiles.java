package co.edu.umb.foodies.backend.service;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.zip.*;

/** Fixed labels and numeric aggregates only. Never put untrusted strings in either writer. */
public final class ReportFiles {
    private ReportFiles() {}
    public static final List<String> KEYS=List.of("visitas","likes","comentarios","resenas","calificacion","favoritos","reservas");

    public static byte[] render(String format,String from,String to,Map<String,Object> now,Map<String,Object> previous) {
        List<List<String>> rows=new ArrayList<>();
        rows.add(List.of("SavorSync",from,to));
        rows.add(List.of("Indicador","Actual","Anterior"));
        for(String key:KEYS)rows.add(List.of(key,number(now,key),number(previous,key)));
        return format.equals("pdf") ? pdf(rows) : xlsx(rows);
    }

    private static String number(Map<String,Object> row,String k){
        return row.get(k) instanceof Number n ? n.toString() : "-";
    }

    private static byte[] pdf(List<List<String>> rows) {
        StringBuilder body=new StringBuilder("BT /F1 13 Tf 60 760 Td 26 TL\n");
        for(var row:rows)body.append("("+String.format(Locale.ROOT,"%-18s %-15s %s",row.toArray())+") Tj T*\n");
        body.append("ET\n");
        String[] objects={
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>",
            "<< /Length "+body.length()+" >>\nstream\n"+body+"endstream"
        };
        var out=new StringBuilder("%PDF-1.4\n");
        var offsets=new StringBuilder("xref\n0 6\n0000000000 65535 f \n");
        int i=1;
        for(var object:objects){
            offsets.append(String.format(Locale.ROOT,"%010d 00000 n \n",out.length()));
            out.append(i++).append(" 0 obj\n").append(object).append("\nendobj\n");
        }
        int start=out.length();
        return out.append(offsets).append("trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n")
            .append(start).append("\n%%EOF\n").toString().getBytes(StandardCharsets.US_ASCII);
    }

    private static void part(ZipOutputStream out,String name,String xml)throws IOException{
        out.putNextEntry(new ZipEntry(name));
        out.write(xml.getBytes(StandardCharsets.UTF_8));
        out.closeEntry();
    }

    private static byte[] xlsx(List<List<String>> rows){
        var buffer=new ByteArrayOutputStream();
        String sheet="http://schemas.openxmlformats.org/spreadsheetml/2006/main";
        String rel="http://schemas.openxmlformats.org/officeDocument/2006/relationships";
        String links="<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\"><Relationship Id=\"rId1\" Type=\""+rel;
        try(var zip=new ZipOutputStream(buffer)){
            part(zip,"[Content_Types].xml","""
                <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
                <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
                <Default Extension="xml" ContentType="application/xml"/>
                <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
                <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
                </Types>""");
            part(zip,"_rels/.rels",links+"/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>");
            part(zip,"xl/workbook.xml","<workbook xmlns=\""+sheet+"\" xmlns:r=\""+rel+"\"><sheets><sheet name=\"Resumen\" sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>");
            part(zip,"xl/_rels/workbook.xml.rels",links+"/worksheet\" Target=\"worksheets/sheet1.xml\"/></Relationships>");
            var xml=new StringBuilder("<worksheet xmlns=\""+sheet+"\"><cols><col min=\"1\" max=\"3\" width=\"20\" customWidth=\"1\"/></cols><sheetData>");
            for(var row:rows){
                xml.append("<row>");
                for(String value:row)xml.append(value.matches("[0-9]+(\\.[0-9]+)?")?
                    "<c><v>"+value+"</v></c>":"<c t=\"inlineStr\"><is><t>"+value+"</t></is></c>");
                xml.append("</row>");
            }
            part(zip,"xl/worksheets/sheet1.xml",xml.append("</sheetData></worksheet>").toString());
        }catch(IOException e){throw new UncheckedIOException(e);}
        return buffer.toByteArray();
    }
}
