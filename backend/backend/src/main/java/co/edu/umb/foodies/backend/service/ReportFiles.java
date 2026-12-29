package co.edu.umb.foodies.backend.service;

import java.io.*;
import java.nio.charset.Charset;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.zip.*;

/** One typed table model, shared by the PDF and spreadsheet writers. */
public final class ReportFiles {
    private ReportFiles(){}
    public static final List<String> KEYS=List.of("visitas","likes","comentarios","resenas","calificacion","favoritos","reservas");
    private static final List<String> LABELS=List.of("Visitas","Me gusta","Comentarios","Reseñas","Calificación","Favoritos","Reservas");
    public static final ZoneId ZONE=ZoneId.of("America/Bogota");
    static final DateTimeFormatter DATE=DateTimeFormatter.ofPattern("dd/MM/uuuu");
    static final DateTimeFormatter TIME=DateTimeFormatter.ofPattern("dd/MM/uuuu HH:mm");
    static final Charset WIN=Charset.forName("windows-1252");
    static final class Table extends ArrayList<List<Object>>{
        Table(String... labels){add(new ArrayList<>(Arrays.asList(labels)));}
        void row(Object... values){add(Arrays.asList(values));}
    }
    private static Object diff(Object a,Object b){
        return a instanceof Number x && b instanceof Number y?Math.round((x.doubleValue()-y.doubleValue())*100)/100d:null;
    }
    public static byte[] business(String format,String name,LocalDate from,LocalDate to,Map<String,Object> data){
        var sheets=new LinkedHashMap<String,Table>();
        var now=(Map<?,?>)data.get("current");
        var prev=(Map<?,?>)data.get("previous");
        var peers=(Map<?,?>)data.get("peers");
        var sum=new Table("Indicador","Periodo","Anterior","Diferencia","Cambio %");
        sheets.put("Resumen",sum);
        for(var k:KEYS){
            var a=now.get(k);var b=prev.get(k);
            var delta=diff(a,b);
            sum.row(LABELS.get(KEYS.indexOf(k)),a,b,delta,
                delta instanceof Number d && b instanceof Number base && base.doubleValue()!=0?
                Math.round(10000*d.doubleValue()/base.doubleValue())/100d:null);
        }
        var visits=new Table("Día","Visitas","Favoritos");
        var bookings=new Table("Día de cita","Estado","Reservas","Personas","Ingresos");
        var social=new Table("Día","Me gusta","Comentarios");
        var reviews=new Table("Día","Reseñas","Calificación");
        sheets.put("Visitas",visits);sheets.put("Reservas",bookings);
        sheets.put("Interacciones",social);sheets.put("Calificaciones",reviews);
        for(Object raw:(List<?>)data.get("trend")){
            var r=(Map<?,?>)raw;
            var day=DATE.format(LocalDate.parse(r.get("dia").toString().substring(0,10)));
            visits.row(day,r.get("visitas"),r.get("favoritos"));
            social.row(day,r.get("likes"),r.get("comentarios"));
            reviews.row(day,r.get("resenas"),r.get("calificacion"));
        }
        for(Object raw:(List<?>)data.get("bookings")){
            var r=(Map<?,?>)raw;
            bookings.row(DATE.format(LocalDate.parse(r.get("dia").toString().substring(0,10))),label(r.get("estado")),
                r.get("cantidad"),r.get("personas"),r.get("ingresos"));
        }
        var comparison=new Table("Indicador","Propio","Media del grupo","Diferencia");
        sheets.put("Comparativas",comparison);
        for(var k:KEYS)if(peers.containsKey(k))comparison.row(LABELS.get(KEYS.indexOf(k)),now.get(k),peers.get(k),diff(now.get(k),peers.get(k)));
        if(peers.containsKey("interacciones")){
            long count=((Number)now.get("likes")).longValue()+((Number)now.get("comentarios")).longValue();
            comparison.row("Interacciones",count,peers.get("interacciones"),diff(count,peers.get("interacciones")));
        }
        var audience=new Table("Dimensión","Grupo","Personas");
        for(Object raw:(List<?>)data.get("audience")){
            var r=(Map<?,?>)raw;
            if(r.get("personas") instanceof Number n&&n.intValue()>=5)
                audience.row(r.get("dimension"),r.get("segmento"),n);
        }
        if(audience.size()>1)sheets.put("Demografía",audience);
        return document(format,name,from,to,sheets);
    }

    private static String label(Object v){
        String s=Objects.toString(v,"");
        return switch(s){
            case "publicacion" -> "Publicación";
            case "baneado" -> "Suspensión";
            case "revisado" -> "Escalado";
            default -> s.isEmpty()?"—":Character.toUpperCase(s.charAt(0))+s.substring(1);
        };
    }

    public static byte[] moderation(String format,LocalDate from,LocalDate to,List<Map<String,Object>> records){
        var sheets=new LinkedHashMap<String,Table>();
        var summary=new Table("Tipo","Estado actual","Reportes","Actuaciones");
        var details=new Table("Reporte","Contenido","Tipo","Estado","Decisión","Responsable","Fecha Bogotá","Justificación interna");
        var ids=new TreeMap<String,Set<Object>>();
        var counts=new TreeMap<String,Integer>();
        for(var r:records){
            var type=label(r.get("tipo_contenido"));
            var state=label(r.get("estado"));
            String k=type+"/"+state;
            ids.computeIfAbsent(k,x->new HashSet<>()).add(r.get("id"));
            if(!"pendiente".equals(r.get("resultado")))counts.merge(k,1,Integer::sum);
            details.row(r.get("id"),r.get("contenido_id"),type,state,label(r.get("resultado")),r.get("responsable"),
               TIME.format(Instant.ofEpochSecond(((Number)r.get("instante")).longValue()).atZone(ZONE)),r.get("notas"));
        }
        ids.forEach((k,set)->summary.row(k.split("/")[0],k.split("/")[1],set.size(),counts.getOrDefault(k,0)));
        sheets.put("Resumen",summary);sheets.put("Actuaciones",details);
        return document(format,"Moderación · Uso interno",from,to,sheets);
    }

    private static byte[] document(String format,String name,LocalDate from,LocalDate to,Map<String,Table> sheets){
        String period=DATE.format(from)+" – "+DATE.format(to)+"    ·    Bogotá, "+TIME.format(ZonedDateTime.now(ZONE));
        return format.equals("pdf")?pdf(name,period,sheets):xlsx(name,period,sheets);
    }
    private static String plain(Object value){
        return Objects.toString(value,"—").replaceAll("[\\p{Cntrl}]"," ");
    }
    private static String escape(Object v){
        return plain(v).replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
    }
    private static void part(ZipOutputStream zip,String path,String s)throws IOException{
        zip.putNextEntry(new ZipEntry(path));
        zip.write(s.getBytes(java.nio.charset.StandardCharsets.UTF_8));zip.closeEntry();
    }
    private static final String XML="http://schemas.openxmlformats.org/";
    private static final String REL=XML+"officeDocument/2006/relationships";
    private static final String NS=XML+"spreadsheetml/2006/main";
    private static final String LINKS="<Relationships xmlns=\""+XML+"package/2006/relationships\">";
    private static String link(int i,String type,String path){
        return "<Relationship Id=\"rId"+i+"\" Type=\""+REL+"/"+type+"\" Target=\""+path+"\"/>";
    }
    private static String content(String file,String kind){
        return "<Override PartName=\"/xl/"+file+"\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml."+kind+"+xml\"/>";
    }
    private static byte[] xlsx(String name,String period,Map<String,Table> sheets){
        var bytes=new ByteArrayOutputStream();
        try(var zip=new ZipOutputStream(bytes)){
            var book=new StringBuilder("<workbook xmlns=\""+NS+"\" xmlns:r=\""+REL+"\"><sheets>");
            var links=new StringBuilder(LINKS);
            var types=new StringBuilder("<Types xmlns=\""+XML+"package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>");
            types.append(content("workbook.xml","sheet.main")).append(content("styles.xml","styles"));
            int i=0;
            for(var entry:sheets.entrySet()){
                i++;
                String path="worksheets/sheet"+i+".xml";
                types.append(content(path,"worksheet"));links.append(link(i,"worksheet",path));
                book.append("<sheet name=\""+entry.getKey()+"\" sheetId=\""+i+"\" r:id=\"rId"+i+"\"/>");
                var table=entry.getValue();
                int cols=table.get(0).size();
                var sheet=new StringBuilder("<worksheet xmlns=\""+NS+"\"><sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"3\" topLeftCell=\"A4\" state=\"frozen\"/></sheetView></sheetViews><cols>");
                for(int c=1;c<=cols;c++){
                    int width=cols==8?(c==8?75:c<3?40:24):c==1?32:22;
                    sheet.append("<col min=\""+c+"\" max=\""+c+"\" width=\""+width+"\" customWidth=\"1\"/>");
                }
                sheet.append("</cols><sheetData>");
                var all=new ArrayList<List<Object>>();
                all.add(List.of("SavorSync · "+name));all.add(List.of(period));all.addAll(table);
                if(table.size()==1)all.add(List.of("Sin datos suficientes"));
                int n=0;
                for(var row:all){
                    sheet.append("<row r=\""+(++n)+"\">");
                    for(Object value:row){
                        if(value instanceof Number){
                            int style=value instanceof Double||value instanceof java.math.BigDecimal?2:0;
                            sheet.append("<c s=\""+style+"\"><v>"+value+"</v></c>");
                        }else sheet.append("<c s=\""+(n==1||n==3?1:0)+"\" t=\"inlineStr\"><is><t>"+escape(value)+"</t></is></c>");
                    }
                    sheet.append("</row>");
                }
                char last=(char)('A'+cols-1);
                sheet.append("</sheetData><autoFilter ref=\"A3:"+last+n+"\"/><mergeCells count=\"2\"><mergeCell ref=\"A1:"+last+"1\"/><mergeCell ref=\"A2:"+last+"2\"/></mergeCells></worksheet>");
                part(zip,"xl/"+path,sheet.toString());
            }
            part(zip,"_rels/.rels",LINKS+link(1,"officeDocument","xl/workbook.xml")+"</Relationships>");
            part(zip,"[Content_Types].xml",types+"</Types>");
            part(zip,"xl/workbook.xml",book+"</sheets></workbook>");
            part(zip,"xl/_rels/workbook.xml.rels",links+link(i+1,"styles","styles.xml")+"</Relationships>");
            part(zip,"xl/styles.xml","<styleSheet xmlns=\""+NS+"\">"+"""
              <fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><color rgb="FFFFFFFF"/></font></fonts>
              <fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FFAE410F"/><bgColor indexed="64"/></patternFill></fill></fills>
              <borders count="1"><border/></borders>
              <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
              <cellXfs count="3"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" applyAlignment="1"><alignment wrapText="1"/></xf>
              <xf numFmtId="0" fontId="1" fillId="2" borderId="0" applyFont="1" applyFill="1"/>
              <xf numFmtId="2" fontId="0" fillId="0" borderId="0" applyNumberFormat="1"/></cellXfs>
              <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>
              """);
        }catch(IOException ex){throw new UncheckedIOException(ex);}
        return bytes.toByteArray();
    }

    private static void line(StringBuilder page,int x,int y,int size,String color,Object raw){
        String s=plain(raw).replace("\\","\\\\").replace("(","\\(").replace(")","\\)");
        page.append(color+" rg BT /F1 "+size+" Tf "+x+" "+y+" Td ("+s+") Tj ET\n");
    }
    private static List<String> wrap(String text,int chars){
        var lines=new ArrayList<String>();
        for(String word:text.split(" ")){
            int last=lines.size()-1;
            if(last>=0 && lines.get(last).length()+1+word.length()<=chars)lines.set(last,lines.get(last)+" "+word);
            else lines.add(word);
        }
        return lines;
    }
    private static final String INK="0.14 0.12 0.11", ORANGE="0.72 0.23 0.04", WHITE="1 1 1";
    private static byte[] pdf(String title,String period,Map<String,Table> sheets){
        List<StringBuilder> pages=new ArrayList<>();
        StringBuilder page=null;
        int y=0;
        for(var section:sheets.entrySet()){
            var t=section.getValue();
            int cols=t.get(0).size(), width=774/cols;
            int chars=(width-10)/5;
            // Un título que no cabe pasa a otra línea entre palabras; nunca se corta.
            var heads=t.get(0).stream().map(v->wrap(plain(v),chars)).toList();
            int tall=heads.stream().mapToInt(List::size).max().orElse(1);
            boolean first=true;
            double high=t.stream().skip(1).mapToDouble(row->row.get(1) instanceof Number n?n.doubleValue():0).max().orElse(0);
            for(int i=1;i<Math.max(2,t.size());i++){
                var row=t.size()==1?List.of("Sin datos suficientes"):t.get(i);
                int count=1;
                boolean empty=t.size()==1; // El aviso ocupa toda la fila, no una columna.
                if(!empty)for(Object v:row)count=Math.max(count,(plain(v).length()+chars-1)/chars);
                for(int a=0;a<count;a++){
                    if(y<48 || first){
                        if(y<128+10*(tall-1)){
                            page=new StringBuilder();
                            pages.add(page);
                            page.append(ORANGE+" rg 0 527 842 68 re f\n");
                            line(page,34,568,17,WHITE,"SavorSync  /  "+title);
                            line(page,34,543,11,WHITE,period);
                            y=501;
                        }
                        line(page,34,y,14,ORANGE,section.getKey());
                        y-=24;
                        int drop=10*(tall-1);
                        page.append(INK+" rg 34 "+(y-5-drop)+" 774 "+(18+drop)+" re f\n");
                        for(int c=0;c<cols;c++)for(int h=0;h<heads.get(c).size();h++)
                            line(page,39+c*width,y-10*h,8,WHITE,heads.get(c).get(h));
                        y-=20+drop;first=false;
                    }
                    if(i%2==1)page.append("1 .95 .91 rg 34 "+(y-4)+" 774 16 re f\n");
                    if(high>0&&a==0&&row.size()>1&&row.get(1) instanceof Number n)
                        page.append("1 .77 .53 rg "+(34+width)+" "+(y-3)+" "+(int)((width-6)*n.doubleValue()/high)+" 14 re f\n");
                    if(empty)line(page,39,y,8,INK,row.get(0));
                    else for(int c=0;c<row.size();c++){
                        String s=plain(row.get(c));
                        if(a*chars<s.length())line(page,39+c*width,y,8,INK,s.substring(a*chars,Math.min(s.length(),(a+1)*chars)));
                    }
                    y-=16;
                }
            }
            y-=16;
        }
        List<String> objects=new ArrayList<>();
        objects.add("<< /Type /Catalog /Pages 2 0 R >>");objects.add("");
        objects.add("<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>");
        var kids=new StringBuilder();
        for(int i=0;i<pages.size();i++){
            int index=4+i*2;
            kids.append(index+" 0 R ");
            var pageData=pages.get(i);
            line(pageData,34,18,9,INK,"SavorSync    /    Uso interno                                          Página "+(i+1)+" de "+pages.size());
            var body=new String(pageData.toString().getBytes(WIN),WIN);
            objects.add("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] /Resources << /Font << /F1 3 0 R >> >> /Contents "+(index+1)+" 0 R >>");
            objects.add("<< /Length "+body.getBytes(WIN).length+" >>\nstream\n"+body+"endstream");
        }
        objects.set(1,"<< /Type /Pages /Kids ["+kids+"] /Count "+pages.size()+" >>");
        var out=new StringBuilder("%PDF-1.4\n");
        int size=objects.size()+1;
        var offsets=new StringBuilder("xref\n0 "+size+"\n0000000000 65535 f \n");
        int i=1;
        for(var object:objects){
            offsets.append(String.format(Locale.ROOT,"%010d 00000 n \n",out.length()));
            out.append(i++).append(" 0 obj\n").append(object).append("\nendobj\n");
        }
        int start=out.length();
        return out.append(offsets).append("trailer\n<< /Size "+size+" /Root 1 0 R >>\nstartxref\n")
            .append(start).append("\n%%EOF\n").toString().getBytes(WIN);
    }
}
