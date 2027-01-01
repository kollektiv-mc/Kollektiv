import java.lang.management.ManagementFactory; import java.nio.file.*;
import com.sun.management.HotSpotDiagnosticMXBean;
public class HeapAgent { public static void premain(String file){ Thread t=new Thread(()->{ String last="";
 HotSpotDiagnosticMXBean b=ManagementFactory.getPlatformMXBean(HotSpotDiagnosticMXBean.class);
 while(true){ try{ String v=Files.readString(Path.of(file)).trim(); if(!v.equals(last)){ b.setVMOption("SoftMaxHeapSize",v); last=v; } }catch(Exception e){} try{Thread.sleep(1000);}catch(InterruptedException e){return;} } },"konnekt-heap"); t.setDaemon(true); t.start(); } }
