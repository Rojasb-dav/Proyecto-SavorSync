package co.edu.umb.foodies.backend;

import co.edu.umb.foodies.backend.service.ReportFiles;
import org.junit.jupiter.api.Test;
import static org.assertj.core.api.Assertions.assertThat;
import java.io.*;
import java.time.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;

class ReportFilesTest {
    private final LocalDate date=LocalDate.of(2026,12,31);

    @Test
    void paginatedSpanishTextAndSpreadsheetDoNotExecuteNotes()throws IOException{
        var rows=new ArrayList<Map<String,Object>>();
        for(int i=0;i<80;i++){
            rows.add(Map.of("id","r"+i,"contenido_id","p"+i,"estado","resuelto","tipo_contenido","publicacion",
                "resultado","advertido","responsable","Sintético","notas","=2+3 & \"áéíóú\" <nota> "+"larga ".repeat(18),
                "instante",date.atTime(23,30).atZone(ReportFiles.ZONE).toEpochSecond()));
        }
        var pdf=new String(ReportFiles.moderation("pdf",date,date,rows),StandardCharsets.ISO_8859_1);
        assertThat(pdf).contains("Página 2 de","Moderación","31/12/2026 23:30","r79");
        int offset=Integer.parseInt(pdf.split("startxref\\n")[1].split("\\n")[0]);
        assertThat(pdf.substring(offset)).startsWith("xref");
        var sheets=0;
        try(var z=new ZipInputStream(new ByteArrayInputStream(ReportFiles.moderation("xlsx",date,date,rows)))){
            ZipEntry entry;
            while((entry=z.getNextEntry())!=null){
                if(!entry.getName().startsWith("xl/worksheets"))continue;
                sheets++;
                String xml=new String(z.readAllBytes(),StandardCharsets.UTF_8);
                assertThat(xml).contains("<autoFilter").doesNotContain("<f>");
                if(sheets==2)assertThat(xml).contains("=2+3 &amp;","áéíóú","&lt;nota&gt;","r79","inlineStr");
            }
        }
        assertThat(sheets).isEqualTo(2);
    }

    @Test
    void emptyReportsStillHaveHeaders(){
        var pdf=ReportFiles.moderation("pdf",date,date,List.of());
        assertThat(new String(pdf,StandardCharsets.ISO_8859_1)).contains("(Sin datos suficientes)","(Estado actual)","(Responsable)","(Fecha Bogotá)","(Justificación)","(interna)");
    }
}
